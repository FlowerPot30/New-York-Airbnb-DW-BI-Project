# New York Airbnb Data Warehouse & BI Project (UrbanStay Analytics)

A batch ETL pipeline that turns raw Airbnb files and weather API data into a dimensional data warehouse in MySQL, ready for reporting in Power BI.

The pipeline ingests five sources, profiles and cleans them with pandas, enriches them with sentiment and weather attributes, and loads two fact tables that share conformed dimensions. The data covers **Albany, New York**, from the Inside Airbnb snapshot of 5 January 2025.

**Stack:** Python (pandas, GeoPandas) · MySQL 8.0 · SQLAlchemy · Docker Compose · Jupyter · NLTK VADER · Open-Meteo API · Power BI

## Questions the warehouse answers

- How do unavailability rate and nightly price vary by room type, neighbourhood, host and season?
- Do superhosts price or fill their listings differently from other hosts?
- How does guest sentiment change over time, by listing and by neighbourhood?
- Does the weather on the review date relate to review volume or sentiment?

## Architecture

```mermaid
flowchart LR
    subgraph SRC[Sources]
        A[calendar.csv]
        B[listings.csv]
        C[reviews.csv]
        D[neighbourhoods.geojson]
        E[Open-Meteo API]
    end

    subgraph ETL[Jupyter container: pandas and GeoPandas]
        F[Ingest] --> G[Profile] --> H[Clean] --> I[Enrich] --> J[Model star schema]
    end

    subgraph DW[Serving layer]
        K[(MySQL 8.0: airbnb_db)]
        L[dim_location.geojson]
    end

    A --> F
    B --> F
    C --> F
    D --> F
    E --> F
    J --> K
    J --> L
    K --> M[Power BI]
    L --> M
```

MySQL and Jupyter run as two containers on one Docker network. MySQL creates its tables from `sql/init.sql` on first start, and the notebook loads them through SQLAlchemy.

## Data sources

| Source | Format | Rows | Grain | Used for |
|---|---|---:|---|---|
| [calendar](https://data.insideairbnb.com/united-states/ny/albany/2025-01-05/data/calendar.csv.gz) | CSV | 156,585 | One listing per day | Price and availability |
| [listings](https://data.insideairbnb.com/united-states/ny/albany/2025-01-05/data/listings.csv.gz) | CSV | 429 | One listing | Listing, host and location attributes |
| [reviews](https://data.insideairbnb.com/united-states/ny/albany/2025-01-05/data/reviews.csv.gz) | CSV | 25,423 | One review | Review text and dates |
| [neighbourhoods](https://data.insideairbnb.com/united-states/ny/albany/2025-01-05/visualisations/neighbourhoods.geojson) | GeoJSON | 17 | One neighbourhood | Ward boundaries |
| [Open-Meteo](https://open-meteo.com) | REST API | 3,292 | One day | Daily weather, 2016-01-01 to 2025-01-04 |

A copy of each source is stored in `data/raw/`, including the weather API response.

## ETL pipeline

### 1. Extract

- Reads the CSV files with pandas and the GeoJSON file with GeoPandas.
- Calls the Open-Meteo historical forecast API for 11 daily weather variables. Responses are cached for one hour, and failed requests are retried up to five times with backoff.
- Saves the API response to `data/raw/daily_weather_data.csv`.

### 2. Profile and clean

Every source is profiled before any change is made. The checks cover data types, nulls, duplicates, date validity, value ranges and orphan keys, as applicable.

| Source | Finding | Treatment |
|---|---|---|
| calendar | `price` stored as text, such as `$70.00` | Strip symbols, cast to float |
| calendar | `adjusted_price` is entirely null | Drop column |
| calendar | No duplicates on `listing_id` + `date`, no orphan listings | None needed |
| listings | 75 columns, most not needed | Keep 23 |
| listings | 15 nulls in `host_is_superhost` | Fill with `f` |
| listings | Nulls in bathrooms, bedrooms, beds and acceptance rate | Fill with `Unknown` |
| reviews | 8 null comments | Fill with `No Comment Provided` |
| neighbourhoods | 2 empty records and an empty `neighbourhood_group` | Drop, leaving 15 wards |
| weather | No values for the first 731 days (2016 and 2017) | Fill with 0 (see [Known limitations](#known-limitations)) |

### 3. Enrich

| Field | Logic |
|---|---|
| `is_booked` | 1 when the calendar shows the night as unavailable, otherwise 0 |
| `sentiment_score` | VADER compound score, from -1 to 1 |
| `sentiment_category` | Positive at 0.05 or above, Negative at -0.05 or below, otherwise Neutral |
| `temperature_mean` | Average of the daily maximum and minimum |
| `is_rainy_day` | Yes when precipitation or rain is above 0 |
| `is_extreme_temp` | Yes when the minimum is below 5 °C or the maximum is above 30 °C |

### 4. Load

- Generates surrogate keys for hosts, listings and locations, and `YYYYMMDD` integer keys for dates.
- Resolves the source IDs to surrogate keys before writing the facts.
- Loads dimensions before facts, so MySQL can enforce the foreign keys.
- Exports `dim_location` to `data/processed/dim_location.geojson`, which keeps the ward polygons available for maps.

## Data model

The model has two fact tables that share the date, listing and location dimensions.

```mermaid
erDiagram
    dim_date ||--o{ fact_bookings : date_key
    dim_listing ||--o{ fact_bookings : listing_key
    dim_host ||--o{ fact_bookings : host_key
    dim_location ||--o{ fact_bookings : location_key
    dim_date ||--o{ fact_reviews : date_key
    dim_listing ||--o{ fact_reviews : listing_key
    dim_location ||--o{ fact_reviews : location_key
    dim_weather |o--o{ fact_reviews : weather_date_key
    dim_date ||--o| dim_weather : weather_date_key

    fact_bookings {
        int booking_id PK
        int date_key FK
        int listing_key FK
        int host_key FK
        int location_key
        float price
        int is_booked
        int minimum_nights
        int maximum_nights
    }
    fact_reviews {
        bigint review_id PK
        int date_key FK
        int listing_key FK
        int location_key
        int weather_date_key FK
        bigint reviewer_id
        text comments
        int review_count
        string sentiment_category
        float sentiment_score
    }
    dim_date {
        int date_key PK
        date date
        int year
        int quarter
        int month
        string day_name
        int is_weekend
    }
    dim_listing {
        int listing_key PK
        bigint listing_id
        string name
        string room_type
        string property_type
        int accommodates
        float review_scores_rating
    }
    dim_host {
        int host_key PK
        bigint host_id
        string host_name
        string is_superhost
        float host_listings_count
    }
    dim_weather {
        int weather_date_key PK
        float temperature_mean
        float precipitation_sum
        float snowfall_sum
        string is_rainy_day
        string is_extreme_temp
    }
    dim_location {
        int location_key PK
        string neighbourhood
        float latitude
        float longitude
        geometry geometry
    }
```

The diagram shows the main columns; `sql/init.sql` has the full definitions.

| Table | Grain | Rows |
|---|---|---:|
| `fact_bookings` | One listing per calendar day | 156,585 |
| `fact_reviews` | One review | 25,423 |
| `dim_date` | One day, 2014-07-01 to 2026-01-15 | 4,217 |
| `dim_weather` | One day | 3,292 |
| `dim_listing` | One listing | 429 |
| `dim_host` | One host | 190 |
| `dim_location` | One ward | 15 |

**Design decisions**

- **Location lives outside MySQL.** `dim_location` is delivered as a GeoJSON file, so `location_key` has no foreign key constraint in the database. Join it in the BI layer.
- **Weather joins to reviews only.** Calendar dates start on 2025-01-05, the day after the weather data ends.
- **Reviews before 2016 have no weather.** Their `weather_date_key` is null, which affects 137 reviews.

## Getting started

You need Docker with Docker Compose, and ports 3306 and 8888 free.

1. Clone the repository and start the containers.

   ```bash
   git clone https://github.com/FlowerPot30/New-York-Airbnb-DW-BI-Project.git
   cd New-York-Airbnb-DW-BI-Project
   docker compose up -d
   ```

2. Open JupyterLab at <http://localhost:8888>. The token is the `JUPYTER_TOKEN` value in `docker-compose.yml`.
3. Open `work/notebooks/airbnb_etl_pipeline.ipynb` and run all cells. The first cell installs the Python packages.
4. Check the load.

   ```sql
   SELECT COUNT(*) FROM fact_bookings;  -- 156585
   SELECT COUNT(*) FROM fact_reviews;   -- 25423
   ```

5. Connect Power BI to `localhost:3306`, database `airbnb_db`, and import `data/processed/dim_location.geojson`, which the notebook creates.

**Running it again:** the notebook appends rows, so a second run fails on duplicate keys. Reset the warehouse first. This deletes the MySQL data volume and recreates empty tables.

```bash
docker compose down -v
docker compose up -d
```

The credentials in `docker-compose.yml` are for local development only. Change them before running this anywhere else.

## Example query

Unavailability rate and average nightly price by room type:

```sql
SELECT l.room_type,
       ROUND(100 * AVG(b.is_booked), 1) AS unavailable_pct,
       ROUND(AVG(b.price), 2)           AS avg_price
FROM fact_bookings b
JOIN dim_listing l ON l.listing_key = b.listing_key
GROUP BY l.room_type;
```

| room_type | unavailable_pct | avg_price |
|---|---:|---:|
| Entire home/apt | 36.4 | 169.97 |
| Private room | 41.5 | 87.76 |
| Shared room | 1.6 | 35.00 |

There is only one shared room in the data, so its figures describe a single listing.

## Project structure

```text
├── data/
│   ├── raw/                         # Source files, including the weather API response
│   │   ├── calendar.csv
│   │   ├── listings.csv
│   │   ├── reviews.csv
│   │   ├── neighbourhoods.geojson
│   │   └── daily_weather_data.csv
│   └── processed/                   # Pipeline output (dim_location.geojson, not committed)
├── notebooks/
│   └── airbnb_etl_pipeline.ipynb    # Full ETL pipeline
├── sql/
│   └── init.sql                     # Warehouse DDL
├── docker-compose.yml               # MySQL and Jupyter services
└── README.md
```

The Power BI report file is not included in this repository.

## Known limitations

- **`is_booked` overstates bookings.** Inside Airbnb does not separate booked nights from nights the host blocked, so the field measures unavailability.
- **Weather for 2016 and 2017 is not real.** The missing values were filled with 0, which also marks all 731 days as extreme temperature. Exclude dates before 2018-01-01 from weather analysis; this affects 946 reviews.
- **Loads are full, not incremental.** The warehouse holds one snapshot and keeps no history of listing or host changes.

## Next steps

- Keep missing weather as null, or backfill it from a source that covers 2016 and 2017.
- Make the load idempotent with truncate-and-load or upserts.
- Split the notebook into Python modules and schedule them with an orchestrator such as Airflow.
- Turn the profiling checks into automated data quality tests.
- Move credentials into an `.env` file.
