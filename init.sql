CREATE DATABASE IF NOT EXISTS airbnb_db;    
USE airbnb_db;

-- 1. ปิดการตรวจสอบ Foreign Key ชั่วคราวเพื่อป้องกัน Error เวลา Drop/Create
SET FOREIGN_KEY_CHECKS = 0;

-- ลบตารางเก่า (ถ้ามี)
DROP TABLE IF EXISTS fact_reviews;
DROP TABLE IF EXISTS fact_bookings;
DROP TABLE IF EXISTS dim_listing;
DROP TABLE IF EXISTS dim_weather;
DROP TABLE IF EXISTS dim_host;
DROP TABLE IF EXISTS dim_location;
DROP TABLE IF EXISTS dim_date;

-- =================================================================
-- SECTION 1: DIMENSION TABLES
-- =================================================================

-- 1.1 dim_date
CREATE TABLE dim_date (
    date_key INT PRIMARY KEY,                  -- เช่น 20230101
    date DATE NOT NULL,
    year INT NOT NULL,
    quarter INT NOT NULL,
    month INT NOT NULL,
    month_name VARCHAR(20) NOT NULL,
    day INT NOT NULL,
    day_of_week INT NOT NULL,                  -- 1=Monday, 7=Sunday
    day_name VARCHAR(20) NOT NULL,
    is_weekend TINYINT(1) NOT NULL             -- 1=Weekend, 0=Weekday
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 1.2 dim_location
CREATE TABLE dim_location (
    location_key INT AUTO_INCREMENT PRIMARY KEY,
    neighbourhood VARCHAR(255) NOT NULL,
    latitude DECIMAL(10, 6),
    longitude DECIMAL(10, 6),
    geometry GEOMETRY NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 1.3 dim_host
CREATE TABLE dim_host (
    host_key INT AUTO_INCREMENT PRIMARY KEY,
    host_id BIGINT NOT NULL,
    host_name VARCHAR(255),
    host_is_superhost VARCHAR(10),
    is_superhost VARCHAR(5),
    host_listings_count INT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 1.4 dim_weather
CREATE TABLE dim_weather (
    date_key INT PRIMARY KEY,
    date DATE NOT NULL,
    weather_code INT,
    temperature_2m_max DECIMAL(5, 2),
    temperature_2m_min DECIMAL(5, 2),
    temperature_mean DECIMAL(5, 2),
    precipitation_sum DECIMAL(5, 2),
    snowfall_sum DECIMAL(5, 2),
    wind_speed_10m_max DECIMAL(5, 2),
    is_rainy_day VARCHAR(5),
    is_extreme_temp VARCHAR(5),
    CONSTRAINT fk_weather_date FOREIGN KEY (date_key) REFERENCES dim_date(date_key) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 1.5 dim_listing
CREATE TABLE dim_listing (
    listing_key INT AUTO_INCREMENT PRIMARY KEY,
    listing_id BIGINT NOT NULL,
    host_key INT,
    location_key INT,
    name TEXT,
    room_type VARCHAR(100),
    property_type VARCHAR(100),
    accommodates INT,
    review_scores_rating DECIMAL(5, 2),
    CONSTRAINT fk_listing_host FOREIGN KEY (host_key) REFERENCES dim_host(host_key) ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT fk_listing_location FOREIGN KEY (location_key) REFERENCES dim_location(location_key) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- =================================================================
-- SECTION 2: FACT TABLES
-- =================================================================

-- 2.1 fact_bookings
CREATE TABLE fact_bookings (
    booking_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    date_key INT NOT NULL,
    listing_key INT,
    host_key INT,
    location_key INT,
    price DECIMAL(10, 2),
    is_booked TINYINT(1) NOT NULL DEFAULT 0,    -- 1=Booked, 0=Available
    minimum_nights INT,
    maximum_nights INT,
    CONSTRAINT fk_bookings_date FOREIGN KEY (date_key) REFERENCES dim_date(date_key) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_bookings_listing FOREIGN KEY (listing_key) REFERENCES dim_listing(listing_key) ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT fk_bookings_host FOREIGN KEY (host_key) REFERENCES dim_host(host_key) ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT fk_bookings_location FOREIGN KEY (location_key) REFERENCES dim_location(location_key) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 2.2 fact_reviews
CREATE TABLE fact_reviews (
    review_id BIGINT PRIMARY KEY,               -- ใช้ ID ของ Review จากต้นทาง
    date_key INT NOT NULL,
    listing_key INT,
    reviewer_id BIGINT,
    comments LONGTEXT,                          -- รองรับข้อความรีวิวยาวๆ
    review_count INT DEFAULT 1,
    sentiment_category VARCHAR(20),
    sentiment_score DECIMAL(5, 4),               -- รองรับค่าระหว่าง -1.0000 ถึง +1.0000
    CONSTRAINT fk_reviews_date FOREIGN KEY (date_key) REFERENCES dim_date(date_key) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_reviews_listing FOREIGN KEY (listing_key) REFERENCES dim_listing(listing_key) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- เปิดการตรวจสอบ Foreign Key กลับมา
SET FOREIGN_KEY_CHECKS = 1;
