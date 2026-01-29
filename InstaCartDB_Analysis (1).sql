/* ============================================
   InstacartDB_analysis.sql
   Part A: Schema cleanup, foreign keys, indexes
   ============================================ */

USE instacart;


-- Load small dimension tables first
LOAD DATA LOCAL INFILE '/Users/masoncapers/Downloads/departments.csv'
INTO TABLE departments
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES;

LOAD DATA LOCAL INFILE '/Users/masoncapers/Downloads/aisles.csv'
INTO TABLE aisles
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES;

LOAD DATA LOCAL INFILE '/Users/masoncapers/Downloads/products.csv'
INTO TABLE products
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES;

-- Load fact tables
LOAD DATA LOCAL INFILE '/Users/masoncapers/Downloads/orders.csv'
INTO TABLE orders
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES;


USE instacart;

-- see how many first orders you have
SELECT COUNT(*) AS first_orders
FROM orders
WHERE order_number = 1;

-- set days_since_prior to NULL for first orders (it should be NULL, not 0)
SET SQL_SAFE_UPDATES = 0;

UPDATE orders
SET days_since_prior = NULL
WHERE order_number = 1;

SET SQL_SAFE_UPDATES = 1;

-- confirm
SELECT
  SUM(order_number = 1 AND days_since_prior IS NULL) AS first_orders_null,
  SUM(order_number = 1 AND days_since_prior = 0)     AS first_orders_still_zero
FROM orders;

-- Load ONE order_products file (use prior; skip order_products.csv to avoid duplicates)
LOAD DATA LOCAL INFILE '/Users/masoncapers/Downloads/order_products_prior.csv'
INTO TABLE order_products
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES;

SET SQL_SAFE_UPDATES = 1;


-- 1) Clean and convert VARCHAR columns that should be numeric
-- days_since_prior is blank for first orders – set blanks to NULL

SET SQL_SAFE_UPDATES = 0;

UPDATE orders
SET days_since_prior = NULL
WHERE TRIM(days_since_prior) = '';

SET SQL_SAFE_UPDATES = 1;

-- Convert string columns in orders to numeric
ALTER TABLE orders
    MODIFY order_number INT,
    MODIFY order_dow TINYINT,
    MODIFY order_hour_of_day TINYINT,
    MODIFY days_since_prior TINYINT;

-- Convert add_to_cart_order and reordered to numeric
ALTER TABLE order_products
    MODIFY add_to_cart_order SMALLINT,
    MODIFY reordered TINYINT(1);

-- 2) Add foreign key constraints

ALTER TABLE products
    ADD CONSTRAINT fk_products_aisles
        FOREIGN KEY (aisle_id) REFERENCES aisles(aisle_id),
    ADD CONSTRAINT fk_products_departments
        FOREIGN KEY (department_id) REFERENCES departments(department_id);

ALTER TABLE order_products
    ADD CONSTRAINT fk_order_products_orders
        FOREIGN KEY (order_id) REFERENCES orders(order_id),
    ADD CONSTRAINT fk_order_products_products
        FOREIGN KEY (product_id) REFERENCES products(product_id);

-- 3) Indexes to improve query performance

CREATE INDEX idx_orders_user_id              ON orders(user_id);
CREATE INDEX idx_orders_dow_hour             ON orders(order_dow, order_hour_of_day);
CREATE INDEX idx_orders_days_since_prior     ON orders(days_since_prior);

CREATE INDEX idx_products_aisle              ON products(aisle_id);
CREATE INDEX idx_products_department         ON products(department_id);
CREATE INDEX idx_products_name               ON products(product_name);

CREATE INDEX idx_order_products_product      ON order_products(product_id);
CREATE INDEX idx_order_products_add_to_cart  ON order_products(add_to_cart_order);
CREATE INDEX idx_order_products_reordered    ON order_products(reordered);


/* ==========================================================
   PART B: Analysis Queries (robust output)
   Paste BELOW your Part A indexes
   ========================================================== */

USE instacart;

-- =========================
-- PRE-CHECKS 
SELECT COUNT(*) AS orders_rows FROM orders;
SELECT COUNT(*) AS order_products_rows FROM order_products;
SELECT COUNT(*) AS products_rows FROM products;
SELECT COUNT(*) AS aisles_rows FROM aisles;
SELECT COUNT(*) AS departments_rows FROM departments;

-- Q1: Total users, orders, products, line-items
SELECT
  (SELECT COUNT(DISTINCT user_id) FROM orders) AS total_users,
  (SELECT COUNT(*) FROM orders)               AS total_orders,
  (SELECT COUNT(*) FROM products)             AS total_products,
  (SELECT COUNT(*) FROM order_products)       AS total_line_items;

-- Q2: Orders by day of week (0=Sun ... 6=Sat in Instacart)
SELECT order_dow, COUNT(*) AS num_orders
FROM orders
GROUP BY order_dow
ORDER BY order_dow;

-- Q3: Orders by hour of day
SELECT order_hour_of_day, COUNT(*) AS num_orders
FROM orders
GROUP BY order_hour_of_day
ORDER BY order_hour_of_day;

-- Q4: Order heatmap base (day x hour)
SELECT order_dow, order_hour_of_day, COUNT(*) AS num_orders
FROM orders
GROUP BY order_dow, order_hour_of_day
ORDER BY order_dow, order_hour_of_day;

-- Q5: Average days between orders (exclude NULLs)
SELECT ROUND(AVG(days_since_prior), 2) AS avg_days_since_prior
FROM orders
WHERE days_since_prior IS NOT NULL;

-- Q6: Average basket size (# items per order)
SELECT ROUND(AVG(item_count), 2) AS avg_items_per_order
FROM (
  SELECT order_id, COUNT(*) AS item_count
  FROM order_products
  GROUP BY order_id
) x;

-- Q7: bonus baskets
WITH user_stats AS (
  SELECT
    user_id,
    COUNT(*) AS num_orders,
    AVG(CASE WHEN days_since_prior IS NOT NULL THEN days_since_prior END) AS avg_days_between_orders
  FROM orders
  GROUP BY user_id
)
SELECT
  CASE
    WHEN num_orders = 1 THEN 'single_order'
    WHEN avg_days_between_orders <= 7  THEN 'once_a_week'
    WHEN avg_days_between_orders <= 14 THEN 'once_2_weeks'
    WHEN avg_days_between_orders >= 30 THEN 'once_a_month'
    ELSE 'between_2_and_4_weeks'
  END AS frequency_bucket,
  COUNT(*) AS num_users
FROM user_stats
GROUP BY frequency_bucket;



-- Q8: Top 15 products by times ordered
SELECT p.product_id, p.product_name, COUNT(*) AS times_ordered
FROM order_products op
JOIN products p ON op.product_id = p.product_id
GROUP BY p.product_id, p.product_name
ORDER BY times_ordered DESC
LIMIT 15;

-- Q9: Top 15 aisles by items ordered
SELECT a.aisle_id, a.aisle, COUNT(*) AS items_ordered
FROM order_products op
JOIN products p ON op.product_id = p.product_id
JOIN aisles a ON p.aisle_id = a.aisle_id
GROUP BY a.aisle_id, a.aisle
ORDER BY items_ordered DESC
LIMIT 15;

-- Q10: Top 15 departments by items ordered
SELECT d.department_id, d.department, COUNT(*) AS items_ordered
FROM order_products op
JOIN products p ON op.product_id = p.product_id
JOIN departments d ON p.department_id = d.department_id
GROUP BY d.department_id, d.department
ORDER BY items_ordered DESC
LIMIT 15;

-- Q11: Overall reorder rate (share of line-items that are reorders)
SELECT
  ROUND(
    AVG(CASE WHEN op.reordered IN (1,'1') THEN 1 ELSE 0 END),
    4
  ) AS overall_reorder_rate
FROM order_products op;



-- Q12: Average orders per user + most active users
SELECT
  ROUND(AVG(order_count), 2) AS avg_orders_per_user,
  MIN(order_count)          AS min_orders_per_user,
  MAX(order_count)          AS max_orders_per_user
FROM (
  SELECT user_id, COUNT(*) AS order_count
  FROM orders
  GROUP BY user_id
) u;



