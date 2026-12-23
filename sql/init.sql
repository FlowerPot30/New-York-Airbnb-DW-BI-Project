CREATE DATABASE IF NOT EXISTS airbnb_db;    
USE airbnb_db;

-- 1. ปิดการตรวจสอบ Foreign Key ชั่วคราว
SET FOREIGN_KEY_CHECKS = 0;

-- ลบตารางเก่า (ถ้ามี)
DROP TABLE IF EXISTS fact_reviews;
DROP TABLE IF EXISTS fact_bookings;
DROP TABLE IF EXISTS dim_listing;
DROP TABLE IF EXISTS dim_host;
DROP TABLE IF EXISTS dim_weather;
DROP TABLE IF EXISTS dim_date;

-- =================================================================
-- SECTION 1: DIMENSION TABLES
-- =================================================================

-- 1.1 dim_date
CREATE TABLE dim_date (
    date_key INT PRIMARY KEY,
    date DATE,
    year INT,
    quarter INT,
    month INT,
    month_name VARCHAR(50),
    day INT,
    day_of_week INT,
    day_name VARCHAR(50),
    is_weekend INT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 1.2 dim_weather
CREATE TABLE dim_weather (
    weather_date_key INT PRIMARY KEY,
    weather_code FLOAT,
    temperature_2m_max FLOAT,
    temperature_2m_min FLOAT,
    temperature_mean FLOAT,
    precipitation_sum FLOAT,
    snowfall_sum FLOAT,
    wind_speed_10m_max FLOAT,
    is_rainy_day VARCHAR(10),
    is_extreme_temp VARCHAR(10),
    -- แก้ไข: เปลี่ยนจาก (date_key) เป็น (weather_date_key) เพื่อให้ตรงกับคอลัมน์ที่มีในตาราง
    CONSTRAINT fk_weather_date FOREIGN KEY (weather_date_key) REFERENCES dim_date(date_key) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 1.4 dim_host
CREATE TABLE dim_host (
    host_key INT AUTO_INCREMENT PRIMARY KEY,
    host_id BIGINT,
    host_name VARCHAR(255),
    host_is_superhost VARCHAR(10),
    is_superhost VARCHAR(10),
    host_listings_count FLOAT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 1.5 dim_listing
CREATE TABLE dim_listing (
    listing_key INT AUTO_INCREMENT PRIMARY KEY,
    listing_id BIGINT,
    name VARCHAR(255),
    room_type VARCHAR(100),
    property_type VARCHAR(100),
    accommodates INT,
    review_scores_rating FLOAT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =================================================================
-- SECTION 2: FACT TABLES
-- =================================================================

-- 2.1 fact_bookings
CREATE TABLE fact_bookings (
    booking_id INT AUTO_INCREMENT PRIMARY KEY,
    date_key INT,
    listing_key INT,
    host_key INT,
    location_key INT,
    price FLOAT,
    is_booked INT,
    minimum_nights INT,
    maximum_nights INT,
    CONSTRAINT fk_bookings_date FOREIGN KEY (date_key) REFERENCES dim_date(date_key) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_bookings_listing FOREIGN KEY (listing_key) REFERENCES dim_listing(listing_key) ON DELETE SET NULL ON UPDATE CASCADE,
    -- แก้ไข: ลบ comma (,) ตัวสุดท้ายทิ้ง
    CONSTRAINT fk_bookings_host FOREIGN KEY (host_key) REFERENCES dim_host(host_key) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 2.2 fact_reviews
CREATE TABLE fact_reviews (
    review_id BIGINT PRIMARY KEY, 
    date_key INT,
    listing_key INT,
    location_key INT,
    weather_date_key INT,
    reviewer_id BIGINT,
    comments TEXT,
    review_count INT,
    sentiment_category VARCHAR(50),
    sentiment_score FLOAT,
    CONSTRAINT fk_reviews_date FOREIGN KEY (date_key) REFERENCES dim_date(date_key) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_reviews_listing FOREIGN KEY (listing_key) REFERENCES dim_listing(listing_key) ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT fk_reviews_weather FOREIGN KEY (weather_date_key) REFERENCES dim_weather(weather_date_key) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- เปิดการตรวจสอบ Foreign Key กลับมา
SET FOREIGN_KEY_CHECKS = 1;
