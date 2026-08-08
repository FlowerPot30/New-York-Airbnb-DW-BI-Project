# 🗽 New York City Airbnb Data Warehouse & BI Project (UrbanStay Analytics)

An end-to-end Data Warehouse and Business Intelligence solution designed for short-term rental property management in New York City. This project processes multi-source data, enforces Data Quality checks, builds a Star Schema in MySQL, and delivers interactive analytics via Power BI.

---

## 📐 System Architecture
### Data Source
1. **Airbnb Dataset**: download New York, United States in 14 June which contains **.csv** and **.geojson** format via
  - [listings.csv.gz](https://data.insideairbnb.com/united-states/ny/new-york-city/2026-06-14/data/listings.csv.gz)
  - [calendar.csv.gz](https://data.insideairbnb.com/united-states/ny/new-york-city/2026-06-14/data/calendar.csv.gz)
  - [reviews.csv.gz](https://data.insideairbnb.com/united-states/ny/new-york-city/2026-06-14/data/reviews.csv.gz)
  - [neighbourhoods.geojson](https://data.insideairbnb.com/united-states/ny/new-york-city/2026-06-14/visualisations/neighbourhoods.geojson)
2. **Meteo API**: you can learn how to use AIP via [open meteo](https://open-meteo.com)
