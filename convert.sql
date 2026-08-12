INSERT INTO dim_location (location_key, neighbourhood, latitude, longitude, geometry)
SELECT 
    location_key, 
    neighbourhood, 
    latitude, 
    longitude, 
    ST_GeomFromText(geometry)
FROM staging_location;
