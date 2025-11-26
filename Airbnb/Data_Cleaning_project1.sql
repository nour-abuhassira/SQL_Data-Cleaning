-- 1. View basic stats

SELECT * FROM ab_nyc_2019;

SELECT COUNT(*) FROM ab_nyc_2019;

SELECT
    SUM(CASE WHEN price IS NULL THEN 1 ELSE 0 END) AS null_price,
    SUM(CASE WHEN neighbourhood_group IS NULL THEN 1 ELSE 0 END) AS null_neighbourhood_group
FROM ab_nyc_2019;

-- 2. Create a Clean Working Table
CREATE TABLE airbnb_clean AS
SELECT * FROM ab_nyc_2019;

-- 3. Data Quality Assessment

-- 3.1 Check missing values
SELECT 
    SUM(CASE WHEN name IS NULL THEN 1 END) AS missing_name,
    SUM(CASE WHEN host_name IS NULL THEN 1 END) AS missing_host_name,
    SUM(CASE WHEN price IS NULL THEN 1 END) AS missing_price
FROM airbnb_clean;

-- 3.2 Identify duplicates
SELECT id, COUNT(*) 
FROM airbnb_clean
GROUP BY id
HAVING COUNT(*) > 1;


-- 3.3 Detect impossible values
SELECT *
FROM airbnb_clean
WHERE price <= 0
   OR latitude NOT BETWEEN -90 AND 90
   OR longitude NOT BETWEEN -180 AND 180;


-- 3.4 Check categorical inconsistencies
SELECT DISTINCT LOWER(room_type) FROM airbnb_clean;

-- 4 Data Cleaning (with queries)

-- 4.1 Remove duplicates
-- Keep only the first occurrence.

-- 1. Add a temporary primary key.
ALTER TABLE airbnb_clean
ADD COLUMN pk INT AUTO_INCREMENT PRIMARY KEY;

-- 2. Delete duplicates (keep smallest pk)
DELETE t1
FROM airbnb_clean t1
JOIN airbnb_clean t2
  ON t1.id = t2.id
 AND t1.pk > t2.pk;

-- 4.2 Standardize text
UPDATE airbnb_clean
SET neighbourhood_group = CONCAT(UCASE(LEFT(neighbourhood_group, 1)), LCASE(SUBSTRING(neighbourhood_group, 2))),
    neighbourhood = CONCAT(UCASE(LEFT(neighbourhood, 1)), LCASE(SUBSTRING(neighbourhood, 2))),
    room_type = CONCAT(UCASE(LEFT(room_type, 1)), LCASE(SUBSTRING(room_type, 2))),
    host_name = CONCAT(UCASE(LEFT(host_name, 1)), LCASE(SUBSTRING(host_name, 2)));

-- 4.3 Clean price values

-- 1. Find median price manually
SELECT price
FROM airbnb_clean
WHERE price > 0
ORDER BY price;

-- 2. Update invalid prices
UPDATE airbnb_clean
SET price = 35
WHERE price <= 0 OR price IS NULL;

-- 4.4 Convert last_review to DATE

-- 1. Replace invalid dates with NULL
UPDATE airbnb_clean
SET last_review = NULL
WHERE last_review = '';

-- 2. Convert the column to DATE
ALTER TABLE airbnb_clean
MODIFY last_review DATE;

-- 4.5 Clean reviews_per_month (convert to DECIMAL)

UPDATE airbnb_clean
SET reviews_per_month = NULLIF(reviews_per_month, '');

ALTER TABLE airbnb_clean
MODIFY reviews_per_month DECIMAL(5,2);

-- 4.6 Remove listings with bad coordinates
DELETE FROM airbnb_clean
WHERE latitude NOT BETWEEN 40 AND 41
   OR longitude NOT BETWEEN -75 AND -73;

-- 4.7 Fix extreme minimum_nights
UPDATE airbnb_clean
SET minimum_nights = 30
WHERE minimum_nights > 365;


-- 5. Transformations

-- 5.1 Create lookup table for room types
CREATE TABLE room_types AS
SELECT DISTINCT room_type
FROM airbnb_clean;

-- 5.2 Create price bands
ALTER TABLE airbnb_clean ADD COLUMN price_band VARCHAR(20);

UPDATE airbnb_clean
SET price_band =
    CASE
        WHEN price < 100 THEN 'Low'
        WHEN price BETWEEN 100 AND 300 THEN 'Medium'
        ELSE 'High'
    END;
    
-- 5.3 Create host table
CREATE TABLE hosts AS
SELECT DISTINCT host_id, host_name
FROM airbnb_clean;

-- 6. Analysis

-- 6.1 Top neighborhoods by revenue
SELECT neighbourhood_group,
       SUM(price) AS total_revenue
FROM airbnb_clean
GROUP BY neighbourhood_group
ORDER BY total_revenue DESC;

-- 6.2 Average price by room type
SELECT room_type, AVG(price) AS avg_price
FROM airbnb_clean
GROUP BY room_type;

-- 6.3 Most active hosts
SELECT host_id, COUNT(*) AS listings
FROM airbnb_clean
GROUP BY host_id
ORDER BY listings DESC
LIMIT 10;

-- 6.4 Check relationship between price & reviews
SELECT price, reviews_per_month
FROM airbnb_clean
WHERE reviews_per_month IS NOT NULL;

-- 7. Create Final View
CREATE VIEW airbnb_summary AS
SELECT 
    neighbourhood_group,
    room_type,
    COUNT(*) AS total_listings,
    AVG(price) AS avg_price,
    AVG(reviews_per_month) AS avg_reviews
FROM airbnb_clean
GROUP BY neighbourhood_group, room_type;

-- 8. Export Cleaned Data
SELECT *
FROM airbnb_clean
INTO OUTFILE '/Users/nour/Downloads/airbnb_cleaned.csv'
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\n';




