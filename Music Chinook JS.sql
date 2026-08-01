/* ======================================================================
   CHINOOK PROJECT — SQL ANALYSIS (MySQL Compatible)
   ====================================================================== */

USE chinook;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- ----------------------------------------------------------------------------OBJECTIVE QUESTIONS----------------------------------------------------------------------------------
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

-- Q1. Does any table have missing values or duplicates? If yes how would you handle it ?

-- Checking for Null Values in employee table --
SELECT * 
FROM employee
WHERE last_name IS NULL 
   OR first_name IS NULL 
   OR title IS NULL 
   OR reports_to IS NULL 
   OR birthdate IS NULL 
   OR hire_date IS NULL 
   OR address IS NULL 
   OR city IS NULL 
   OR state IS NULL 
   OR country IS NULL 
   OR postal_code IS NULL 
   OR phone IS NULL 
   OR fax IS NULL 
   OR email IS NULL;

-- Handling Null Values in employee table --
SELECT 
    employee_id, 
    COALESCE(reports_to, 'N/A') AS reports_to 
FROM employee;

-- Checking for Null Values in customer table --
SELECT *
FROM customer
WHERE first_name IS NULL 
   OR last_name IS NULL 
   OR company IS NULL 
   OR address IS NULL 
   OR city IS NULL 
   OR state IS NULL 
   OR country IS NULL 
   OR postal_code IS NULL 
   OR phone IS NULL 
   OR fax IS NULL 
   OR email IS NULL 
   OR support_rep_id IS NULL;

-- Handling Null Values in customer table --     
SELECT 
    customer_id,
    first_name,
    last_name,
    COALESCE(company,'N/A') AS company,
    address,
    city,
    COALESCE(state,'Unknown') AS state,
    country,
    COALESCE(postal_code,'N/A') AS postal_code,
    COALESCE(phone,'Not Provided') AS phone,
    COALESCE(fax,'N/A') AS fax,
    email,
    support_rep_id
FROM customer;

-- Checking for Null Values in track table --
SELECT * 
FROM track 
WHERE name IS NULL 
   OR album_id IS NULL 
   OR media_type_id IS NULL 
   OR genre_id IS NULL 
   OR composer IS NULL 
   OR milliseconds IS NULL 
   OR bytes IS NULL 
   OR unit_price IS NULL;

-- Handling Null Values in track table --
SELECT
    track_id,
    name,
    album_id,
    media_type_id,
    genre_id,
    COALESCE(composer,'N/A') AS composer,
    milliseconds,
    bytes,
    unit_price
FROM track;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Q2. Find the top-selling tracks and top artist in the USA and identify their most famous genres.

-- The top-selling tracks in USA -- 
SELECT 
    t.track_id,
    t.name AS track_name,
    SUM(il.quantity) AS Top_Selling_quantity
FROM track AS t 
JOIN invoice_line AS il ON t.track_id = il.track_id
JOIN invoice i ON il.invoice_id = i.invoice_id
JOIN customer c ON i.customer_id = c.customer_id
WHERE c.country = 'USA'
GROUP BY t.track_id, t.name
ORDER BY Top_Selling_quantity DESC
LIMIT 15;

-- Top artist in the USA --
SELECT 
    ar.artist_id,
    ar.name AS artist_name,
    SUM(il.quantity) AS total_quantity_sold
FROM track AS t
JOIN album al ON t.album_id = al.album_id
JOIN artist ar ON al.artist_id = ar.artist_id
JOIN invoice_line il ON t.track_id = il.track_id
JOIN invoice i ON il.invoice_id = i.invoice_id
JOIN customer c ON i.customer_id = c.customer_id
WHERE c.country = 'USA'
GROUP BY ar.artist_id, ar.name
ORDER BY total_quantity_sold DESC
LIMIT 1;

-- Most Famous Genres of the Top Artist --
SELECT
    g.genre_id,
    g.name AS genre,
    SUM(il.quantity) AS total_quantity_sold
FROM track t 
JOIN genre g ON t.genre_id = g.genre_id
JOIN invoice_line il ON t.track_id = il.track_id
JOIN invoice i ON il.invoice_id = i.invoice_id
JOIN customer c ON i.customer_id = c.customer_id
JOIN album al ON t.album_id = al.album_id
JOIN artist ar ON al.artist_id = ar.artist_id
WHERE c.country = 'USA' 
  AND ar.artist_id = (
      SELECT ar_sub.artist_id
      FROM track t_sub
      JOIN album al_sub ON t_sub.album_id = al_sub.album_id
      JOIN artist ar_sub ON al_sub.artist_id = ar_sub.artist_id
      JOIN invoice_line il_sub ON t_sub.track_id = il_sub.track_id
      JOIN invoice i_sub ON il_sub.invoice_id = i_sub.invoice_id
      JOIN customer c_sub ON i_sub.customer_id = c_sub.customer_id
      WHERE c_sub.country = 'USA'
      GROUP BY ar_sub.artist_id
      ORDER BY SUM(il_sub.quantity) DESC
      LIMIT 1
  ) 
GROUP BY g.genre_id, g.name
ORDER BY total_quantity_sold DESC
LIMIT 15;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Q3. What is the customer demographic breakdown (location) of Chinook's customer base?

SELECT 
    country,
    COALESCE(state, 'Not Available') AS state,
    city,
    COUNT(customer_id) AS total_customer
FROM customer
GROUP BY country, state, city
ORDER BY country, state, city;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Q4. Calculate the total revenue and number of invoices for each country, state, and city:

SELECT
    c.country,
    COALESCE(c.state, 'Not Available') AS state,
    c.city,
    SUM(i.total) AS total_revenue,
    COUNT(i.invoice_id) AS number_of_invoice
FROM customer AS c
JOIN invoice i ON c.customer_id = i.customer_id
GROUP BY c.country, c.state, c.city
ORDER BY total_revenue DESC;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Q5. Find the top 5 customers by total revenue in each country

WITH country_wise_revenue AS (
    SELECT
        c.customer_id,
        CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
        c.country,
        SUM(i.total) AS total_revenue
    FROM customer AS c
    JOIN invoice AS i ON c.customer_id = i.customer_id
    GROUP BY c.country, c.customer_id, customer_name
),
top_customers AS (
    SELECT 
        customer_id,
        customer_name,
        country,
        total_revenue,
        RANK() OVER(PARTITION BY country ORDER BY total_revenue DESC) AS ranking
    FROM country_wise_revenue
)
SELECT 
    customer_id,
    customer_name,
    country,
    total_revenue
FROM top_customers
WHERE ranking <= 5
ORDER BY country, ranking;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Q6. Identify the top-selling track for each customer

WITH customer_track_purchases AS (
    SELECT 
        c.customer_id,
        CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
        t.track_id,
        t.name AS track_name,
        SUM(il.quantity) AS track_quantity,
        ROW_NUMBER() OVER(
            PARTITION BY c.customer_id 
            ORDER BY SUM(il.quantity) DESC, t.track_id ASC
        ) AS top_rank
    FROM customer c
    JOIN invoice i ON c.customer_id = i.customer_id
    JOIN invoice_line il ON i.invoice_id = il.invoice_id
    JOIN track t ON il.track_id = t.track_id
    GROUP BY c.customer_id, customer_name, t.track_id, t.name
)
SELECT 
    customer_id,
    customer_name,
    track_name,
    track_quantity
FROM customer_track_purchases
WHERE top_rank = 1
ORDER BY customer_id;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Q7. Are there any patterns or trends in customer purchasing behavior?

-- Frequency of Purchases --
SELECT 
    c.customer_id,
    CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
    YEAR(i.invoice_date) AS year,
    COUNT(i.invoice_id) AS purchase_count
FROM customer c 
JOIN invoice i ON c.customer_id = i.customer_id
GROUP BY c.customer_id, customer_name, year
ORDER BY c.customer_id, year DESC;

-- Average Order Value per Customer --
SELECT
    c.customer_id,
    CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
    ROUND(AVG(i.total), 2) AS average_order_value
FROM customer c 
JOIN invoice i ON c.customer_id = i.customer_id
GROUP BY c.customer_id, customer_name
ORDER BY average_order_value DESC;

-- Total Revenue per Customer --
SELECT 
    c.customer_id,
    CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
    SUM(i.total) AS total_revenue
FROM customer c
JOIN invoice i ON c.customer_id = i.customer_id
GROUP BY c.customer_id, customer_name
ORDER BY total_revenue DESC; 

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Q8. What is the customer churn rate?

WITH Churn_checking_date AS (
    SELECT DATE_SUB(MAX(invoice_date), INTERVAL 1 YEAR) AS checking_date
    FROM invoice
),
churn_customer AS (
    SELECT
        c.customer_id,
        CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
        MAX(i.invoice_date) AS customer_last_date
    FROM customer AS c
    JOIN invoice AS i ON c.customer_id = i.customer_id
    GROUP BY c.customer_id, customer_name	
    HAVING MAX(i.invoice_date) IS NULL 
        OR MAX(i.invoice_date) < (SELECT checking_date FROM Churn_checking_date)
)
SELECT (SELECT COUNT(*) FROM churn_customer) / (SELECT COUNT(*) FROM customer) * 100 AS churn_rate;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Q9. Calculate percentage of total sales contributed by genre in USA & best-selling artists

WITH genre_wise_contribution_in_USA AS (
    SELECT
        SUM(il.quantity * t.unit_price) AS sales,
        g.name AS genre_name
    FROM invoice_line AS il
    JOIN track AS t ON il.track_id = t.track_id
    JOIN genre AS g ON t.genre_id = g.genre_id
    JOIN invoice AS i ON il.invoice_id = i.invoice_id
    JOIN customer AS c ON i.customer_id = c.customer_id
    WHERE c.country = 'USA'
    GROUP BY genre_name
),
each_genre_contributed_percentage AS (
    SELECT SUM(sales) AS total_sales
    FROM genre_wise_contribution_in_USA
)
SELECT 
    genre_name,
    sales,
    ROUND(sales / (SELECT total_sales FROM each_genre_contributed_percentage) * 100, 2) AS percentage_of_genre
FROM genre_wise_contribution_in_USA 
ORDER BY sales DESC;

-- Best-selling artists per genre in USA --
WITH selling_count AS (
    SELECT
        SUM(il.quantity * t.unit_price) AS sales,
        g.name AS genre_name,
        a.name AS artist_name
    FROM invoice_line AS il
    JOIN track AS t ON il.track_id = t.track_id
    JOIN genre AS g ON t.genre_id = g.genre_id
    JOIN invoice AS i ON il.invoice_id = i.invoice_id
    JOIN customer AS c ON i.customer_id = c.customer_id
    JOIN album AS al ON t.album_id = al.album_id
    JOIN artist AS a ON al.artist_id = a.artist_id
    WHERE c.country = 'USA'
    GROUP BY genre_name, artist_name
)
SELECT 
    genre_name,
    artist_name,
    sales,
    DENSE_RANK() OVER(PARTITION BY genre_name ORDER BY sales DESC) AS artist_rank
FROM selling_count
ORDER BY genre_name, artist_rank;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------   
-- Q10. Find customers who have purchased tracks from at least 3 different genres    
    
SELECT
    c.customer_id,
    CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
    COUNT(DISTINCT g.genre_id) AS genre_count
FROM customer AS c
JOIN invoice i ON c.customer_id = i.customer_id
JOIN invoice_line il ON i.invoice_id = il.invoice_id
JOIN track AS t ON il.track_id = t.track_id
JOIN genre AS g ON t.genre_id = g.genre_id
GROUP BY c.customer_id, customer_name
HAVING genre_count >= 3
ORDER BY genre_count DESC;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------   
-- Q11. Rank genres based on their sales performance in the USA
    
WITH SalesPerformance AS (
    SELECT
        g.name AS genre_name,
        SUM(il.quantity * t.unit_price) AS Sales_Performance
    FROM track t 
    JOIN invoice_line il ON t.track_id = il.track_id
    JOIN invoice i ON il.invoice_id = i.invoice_id
    JOIN customer c ON i.customer_id = c.customer_id
    JOIN genre g ON t.genre_id = g.genre_id
    WHERE c.country = 'USA'
    GROUP BY genre_name
)
SELECT 
    genre_name,
    Sales_Performance,
    DENSE_RANK() OVER(ORDER BY Sales_Performance DESC) AS Ranking 
FROM SalesPerformance;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------    
-- Q12. Identify customers who have not made a purchase in the last 3 months

SELECT DISTINCT 
    c.customer_id,
    CONCAT(c.first_name, ' ', c.last_name) AS customer_name
FROM customer c 
JOIN invoice i ON c.customer_id = i.customer_id
WHERE i.invoice_date <= (SELECT MAX(invoice_date) FROM invoice) - INTERVAL 3 MONTH
ORDER BY c.customer_id;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- -------------------------------------------------------------------------SUBJECTIVE QUESTIONS------------------------------------------------------------------------------------
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

-- Q1. Recommend three albums from the new record label prioritised for promotion in USA

SELECT
    g.name AS genre_name,
    al.title AS new_record_label,
    SUM(il.quantity * t.unit_price) AS Sales_Analysis,
    DENSE_RANK() OVER(ORDER BY SUM(il.quantity * t.unit_price) DESC) AS ranking
FROM track t 
JOIN album al ON t.album_id = al.album_id
JOIN invoice_line il ON t.track_id = il.track_id
JOIN invoice i ON il.invoice_id = i.invoice_id
JOIN customer c ON i.customer_id = c.customer_id
JOIN genre g ON t.genre_id = g.genre_id
WHERE c.country = 'USA'
GROUP BY g.name, al.title
ORDER BY ranking
LIMIT 3;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------		
-- Q2. Determine the top-selling genres in countries other than the USA

SELECT
    g.genre_id,
    g.name AS genre_name,
    SUM(il.quantity) AS total_quantity_sold,
    ROUND(SUM(il.quantity * il.unit_price), 2) AS total_revenue
FROM track t 
JOIN genre g ON t.genre_id = g.genre_id
JOIN invoice_line il ON t.track_id = il.track_id
JOIN invoice i ON il.invoice_id = i.invoice_id
JOIN customer c ON i.customer_id = c.customer_id
WHERE c.country <> 'USA'
GROUP BY g.genre_id, g.name
ORDER BY total_quantity_sold DESC;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------        
-- Q3. Customer Purchasing Behavior Analysis (Long-term vs New)

WITH customerPurchaseStats AS (
    SELECT 
        c.customer_id,
        COUNT(il.invoice_id) AS purchase_frequency,
        SUM(il.quantity) AS total_item_purchased,
        SUM(i.total) AS total_amount_spend,
        AVG(i.total) AS Avg_amount_spend,
        DATEDIFF(MAX(i.invoice_date), MIN(i.invoice_date)) AS customer_tenure_days
    FROM customer c 
    JOIN invoice i ON c.customer_id = i.customer_id
    JOIN invoice_line il ON i.invoice_id = il.invoice_id
    GROUP BY c.customer_id
),
CustomerSegment AS (
    SELECT
        customer_id,
        purchase_frequency,
        total_item_purchased,
        total_amount_spend,
        Avg_amount_spend,
        customer_tenure_days,
        CASE
            WHEN customer_tenure_days < 365 THEN 'New' 
            ELSE 'Long_Term' 
        END AS customer_segment
    FROM customerPurchaseStats
)
SELECT
    customer_segment,
    ROUND(AVG(purchase_frequency), 2) AS avg_purchase_frequency,
    ROUND(AVG(total_item_purchased), 2) AS avg_basket_size,
    ROUND(AVG(total_amount_spend), 2) AS avg_spending_amount,
    ROUND(AVG(Avg_amount_spend), 2) AS avg_order_value
FROM CustomerSegment
GROUP BY customer_segment;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Q4. Product Affinity Analysis

-- (i) Genre Affinity Analysis
WITH track_combination AS (
    SELECT
        il1.track_id AS track1,
        il2.track_id AS track2,
        COUNT(*) AS time_purchased_together
    FROM invoice_line il1
    JOIN invoice_line il2 ON il1.invoice_id = il2.invoice_id AND il1.track_id < il2.track_id
    GROUP BY track1, track2
),
genre_combination AS (
    SELECT 
        t1.genre_id AS genre_id_1,
        t2.genre_id AS genre_id_2,
        COUNT(*) AS times_purchased_together
    FROM track_combination tc 
    JOIN track t1 ON tc.track1 = t1.track_id
    JOIN track t2 ON tc.track2 = t2.track_id
    WHERE t1.genre_id <> t2.genre_id
    GROUP BY t1.genre_id, t2.genre_id
)
SELECT
    g1.name AS genre_1,
    g2.name AS genre_2,
    gc.times_purchased_together
FROM genre_combination gc
JOIN genre g1 ON gc.genre_id_1 = g1.genre_id
JOIN genre g2 ON gc.genre_id_2 = g2.genre_id
ORDER BY gc.times_purchased_together DESC;

-- (ii) Artist Affinity Analysis --
WITH track_combination AS (
    SELECT
        il1.track_id AS track1,
        il2.track_id AS track2,
        COUNT(*) AS time_purchased_together
    FROM invoice_line il1
    JOIN invoice_line il2 ON il1.invoice_id = il2.invoice_id AND il1.track_id < il2.track_id
    GROUP BY track1, track2
),
artist_combination AS (
    SELECT
        a1.artist_id AS artist1,
        a2.artist_id AS artist2,
        COUNT(*) AS time_purchased_together
    FROM track_combination tc
    JOIN track t1 ON tc.track1 = t1.track_id
    JOIN album al1 ON t1.album_id = al1.album_id
    JOIN artist a1 ON al1.artist_id = a1.artist_id
    JOIN track t2 ON tc.track2 = t2.track_id
    JOIN album al2 ON t2.album_id = al2.album_id
    JOIN artist a2 ON al2.artist_id = a2.artist_id
    WHERE a1.artist_id <> a2.artist_id
    GROUP BY a1.artist_id, a2.artist_id
)
SELECT 
    a1.name AS artist_1,
    a2.name AS artist_2,
    ac.time_purchased_together
FROM artist_combination ac
JOIN artist a1 ON ac.artist1 = a1.artist_id
JOIN artist a2 ON ac.artist2 = a2.artist_id
ORDER BY ac.time_purchased_together DESC;

-- (iii) Album Affinity Analysis --
WITH track_combination AS (
    SELECT
        il1.track_id AS track1,
        il2.track_id AS track2,
        COUNT(*) AS time_purchased_together
    FROM invoice_line il1
    JOIN invoice_line il2 ON il1.invoice_id = il2.invoice_id AND il1.track_id < il2.track_id
    GROUP BY track1, track2
),
album_combination AS (
    SELECT
        al1.album_id AS album_1,
        al2.album_id AS album_2,
        COUNT(*) AS time_purchased_together
    FROM track_combination tc
    JOIN track t1 ON tc.track1 = t1.track_id
    JOIN album al1 ON t1.album_id = al1.album_id
    JOIN track t2 ON tc.track2 = t2.track_id
    JOIN album al2 ON t2.album_id = al2.album_id
    WHERE al1.album_id <> al2.album_id
    GROUP BY al1.album_id, al2.album_id
)
SELECT
    al1.title AS album_1,
    al2.title AS album_2,
    ac.time_purchased_together
FROM album_combination ac
JOIN album al1 ON ac.album_1 = al1.album_id
JOIN album al2 ON ac.album_2 = al2.album_id
ORDER BY ac.time_purchased_together DESC;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Q5. Regional Market Analysis: Purchasing behaviors and churn rates by region

-- Regional Purchase Behavior --
WITH purchase_frequency AS (
    SELECT
        c.customer_id,
        COUNT(i.invoice_id) AS total_purchase_frequency,
        SUM(i.total) AS total_Spending,
        AVG(i.total) AS avg_order_value
    FROM invoice i 
    JOIN customer c ON i.customer_id = c.customer_id
    GROUP BY c.customer_id
),
customer_region AS (
    SELECT
        c.customer_id,
        c.country,
        COALESCE(c.state, 'Not Available') AS state,
        c.city,
        pf.total_purchase_frequency,
        pf.total_Spending,
        pf.avg_order_value
    FROM customer c 
    JOIN purchase_frequency pf ON c.customer_id = pf.customer_id
)
SELECT
    country,
    state,
    city,
    COUNT(DISTINCT customer_id) AS total_Customer,
    SUM(total_purchase_frequency) AS total_purchase,
    ROUND(SUM(total_Spending), 2) AS total_spending,
    ROUND(AVG(avg_order_value), 2) AS avg_order_value,
    ROUND(AVG(total_purchase_frequency), 2) AS avg_purchase_frequency
FROM customer_region
GROUP BY country, state, city
ORDER BY total_spending DESC;

-- Churn Rate by Region (Fixed CURDATE bug) --
WITH region_churn_rate AS (
    SELECT 
        c.customer_id,
        c.country,
        COALESCE(c.state, 'Not Available') AS state,
        c.city,
        MAX(i.invoice_date) AS latest_date_purchased
    FROM customer c 
    JOIN invoice i ON c.customer_id = i.customer_id
    GROUP BY c.customer_id, c.country, state, c.city
),
churn_customer AS (
    SELECT
        country,
        state,
        city,
        COUNT(customer_id) AS churn_customer
    FROM region_churn_rate        
    WHERE latest_date_purchased < (SELECT MAX(invoice_date) FROM invoice) - INTERVAL 1 YEAR
    GROUP BY country, state, city
)
SELECT
    cc.country,
    cc.state,
    cc.city,
    cc.churn_customer,
    COUNT(c.customer_id) AS total_customer,
    ROUND((cc.churn_customer / COUNT(c.customer_id)) * 100, 2) AS churn_rate
FROM churn_customer cc
JOIN customer c ON cc.country = c.country AND cc.state = COALESCE(c.state, 'Not Available') AND cc.city = c.city
GROUP BY cc.country, cc.state, cc.city, cc.churn_customer
ORDER BY churn_rate DESC;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------        
-- Q6. Customer Risk Profiling (Fixed CURDATE bug)

WITH customer_profile AS (
    SELECT
        c.customer_id,
        CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
        c.country,
        COALESCE(c.state, 'Not Available') AS state,
        c.city,
        MAX(i.invoice_date) AS last_purchase_date,
        COUNT(i.invoice_id) AS purchase_frequency,
        SUM(i.total) AS total_spending,
        AVG(i.total) AS avg_order_value,
        CASE 
            WHEN MAX(i.invoice_date) < (SELECT MAX(invoice_date) FROM invoice) - INTERVAL 1 YEAR THEN 'High Risk'
            WHEN SUM(i.total) < 100 THEN 'Medium Risk'
            ELSE 'Low Risk'
        END AS risk_profile
    FROM customer c 
    JOIN invoice i ON c.customer_id = i.customer_id
    GROUP BY c.customer_id, customer_name, c.country, state, c.city
),
risk_summary AS (
    SELECT
        country, state, city, risk_profile,
        COUNT(customer_id) AS num_customer,
        ROUND(AVG(total_spending), 2) AS avg_total_spending,
        ROUND(AVG(purchase_frequency), 2) AS avg_purchase_frequency,
        ROUND(AVG(avg_order_value), 2) AS avg_order_value
    FROM customer_profile
    GROUP BY country, state, city, risk_profile
)
SELECT * 
FROM risk_summary
ORDER BY risk_profile, avg_total_spending DESC;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Q7. Customer Lifetime Value Modelling & Churn Analysis (Fixed CURDATE bugs)

WITH customer_lifestyle_analysis AS (
    SELECT
        c.customer_id,
        CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
        c.country,
        COALESCE(c.state, 'Not Available') AS state,
        c.city,
        MIN(i.invoice_date) AS first_purchase_date,
        MAX(i.invoice_date) AS last_purchase_date,
        DATEDIFF(MAX(i.invoice_date), MIN(i.invoice_date)) AS customer_tenure_days,
        COUNT(i.invoice_id) AS total_purchase,
        SUM(i.total) AS total_spending,
        AVG(i.total) AS avg_order_value,
        CASE 
            WHEN MAX(i.invoice_date) < (SELECT MAX(invoice_date) FROM invoice) - INTERVAL 1 YEAR THEN 'Churn' 
            ELSE 'Active' 
        END AS status,
        CASE
            WHEN DATEDIFF(MAX(i.invoice_date), MIN(i.invoice_date)) >= 365 THEN 'Long term' 
            ELSE 'Short term'
        END AS customer_segment,
        ROUND(SUM(i.total) / GREATEST(DATEDIFF(MAX(i.invoice_date), MIN(i.invoice_date)), 1) * 365, 2) AS predicted_annual_value
    FROM customer c
    JOIN invoice i ON c.customer_id = i.customer_id
    GROUP BY c.customer_id, customer_name, c.country, state, c.city
)
SELECT * FROM customer_lifestyle_analysis;

-- Segment Aggregation --
WITH customer_lifestyle_analysis AS (
    SELECT
        c.customer_id,
        DATEDIFF(MAX(i.invoice_date), MIN(i.invoice_date)) AS customer_tenure_days,
        SUM(i.total) AS total_spending,
        CASE 
            WHEN MAX(i.invoice_date) < (SELECT MAX(invoice_date) FROM invoice) - INTERVAL 1 YEAR THEN 'Churn' 
            ELSE 'Active' 
        END AS status,
        CASE
            WHEN DATEDIFF(MAX(i.invoice_date), MIN(i.invoice_date)) >= 365 THEN 'Long term' 
            ELSE 'Short term'
        END AS customer_segment,
        SUM(i.total) / GREATEST(DATEDIFF(MAX(i.invoice_date), MIN(i.invoice_date)), 1) * 365 AS predicted_annual_value
    FROM customer c
    JOIN invoice i ON c.customer_id = i.customer_id
    GROUP BY c.customer_id
)
SELECT
    customer_segment,
    status AS customer_status,
    COUNT(customer_id) AS num_customer,
    ROUND(AVG(customer_tenure_days), 2) AS avg_tenure_days,
    ROUND(AVG(total_spending), 2) AS avg_lifetime_value,
    ROUND(AVG(predicted_annual_value), 2) AS avg_predicted_annual_value
FROM customer_lifestyle_analysis 
GROUP BY customer_segment, status;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Q10. Album Release Year Addition (Safe to run multiple times without Error 1060)

-- Commented out ALTER TABLE line so script runs cleanly without Error 1060
-- ALTER TABLE album ADD COLUMN releaseyear INT;

SELECT * FROM album;

UPDATE album SET releaseyear = 2017 WHERE album_id = 1;
UPDATE album SET releaseyear = 2017 WHERE album_id = 2;
UPDATE album SET releaseyear = 2017 WHERE album_id = 3;
UPDATE album SET releaseyear = 2017 WHERE album_id = 4;
UPDATE album SET releaseyear = 2017 WHERE album_id = 5;
UPDATE album SET releaseyear = 2018 WHERE album_id = 6;
UPDATE album SET releaseyear = 2018 WHERE album_id = 7;
UPDATE album SET releaseyear = 2018 WHERE album_id = 8;
UPDATE album SET releaseyear = 2018 WHERE album_id = 9;
UPDATE album SET releaseyear = 2018 WHERE album_id = 10;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Q11. Purchasing behavior of customers based on geographical location

WITH tracks_per_customer AS (
    SELECT 
        i.customer_id,
        SUM(il.quantity) AS total_tracks
    FROM invoice i
    JOIN invoice_line il ON i.invoice_id = il.invoice_id
    GROUP BY i.customer_id
),
customer_spending AS (
    SELECT 
        c.country,
        c.customer_id,
        SUM(i.total) AS total_spent,
        tpc.total_tracks
    FROM customer c
    JOIN invoice i ON c.customer_id = i.customer_id
    JOIN tracks_per_customer tpc ON c.customer_id = tpc.customer_id
    GROUP BY c.country, c.customer_id, tpc.total_tracks
)
SELECT 
    cs.country,
    COUNT(DISTINCT cs.customer_id) AS number_of_customers,
    ROUND(AVG(cs.total_spent), 2) AS average_amount_spent_per_customer,
    ROUND(AVG(cs.total_tracks), 2) AS average_tracks_purchased_per_customer
FROM customer_spending cs
GROUP BY cs.country
ORDER BY average_amount_spent_per_customer DESC;

-- --------------------------------------------------------------------------------END-------------------------------------------------------------------------------------------
-- --------------------------------------------------------------------------------END----------------------------------------------------------------------------------------------------------