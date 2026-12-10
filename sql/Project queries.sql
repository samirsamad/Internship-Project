-- =====================================================================
-- OLIST E-COMMERCE PROJECT — POSTGRESQL SETUP & SQL PRACTICE
-- =====================================================================

-- ---------------------------------------------------------------------
-- SECTION 1: CREATE TABLES
-- Created in dependency order: lookups/parents first, then children.
-- ---------------------------------------------------------------------

DROP TABLE IF EXISTS order_reviews;
DROP TABLE IF EXISTS order_payments;
DROP TABLE IF EXISTS order_items;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS products;
DROP TABLE IF EXISTS sellers;
DROP TABLE IF EXISTS customers;
DROP TABLE IF EXISTS category_translation;
DROP TABLE IF EXISTS geolocation;

-- Category translation (no FK dependencies)
CREATE TABLE category_translation (
    product_category_name          varchar(60) PRIMARY KEY,
    product_category_name_english  varchar(50) NOT NULL
);

-- Customers
CREATE TABLE customers (
    customer_id                 char(32) PRIMARY KEY,
    customer_unique_id          char(32) NOT NULL,
    customer_zip_code_prefix    varchar(5),
    customer_city               varchar(50),
    customer_state              char(2)
);

-- Sellers
CREATE TABLE sellers (
    seller_id              char(32) PRIMARY KEY,
    seller_zip_code_prefix varchar(5),
    seller_city            varchar(50),
    seller_state           char(2)
);

-- Products (product_category_name can be NULL — 610 rows have no category)
CREATE TABLE products (
    product_id                   char(32) PRIMARY KEY,
    product_category_name        varchar(60),
    product_name_lenght          smallint,
    product_description_lenght  integer,
    product_photos_qty           smallint,
    product_weight_g             integer,
    product_length_cm            integer,
    product_height_cm            integer,
    product_width_cm             integer,
    CONSTRAINT fk_products_category
        FOREIGN KEY (product_category_name)
        REFERENCES category_translation (product_category_name)
);

-- Orders (several date columns can be NULL depending on order_status)
CREATE TABLE orders (
    order_id                        char(32) PRIMARY KEY,
    customer_id                     char(32) NOT NULL,
    order_status                    varchar(20),
    order_purchase_timestamp        timestamp,
    order_approved_at               timestamp,
    order_delivered_carrier_date    timestamp,
    order_delivered_customer_date   timestamp,
    order_estimated_delivery_date   timestamp,
    CONSTRAINT fk_orders_customer
        FOREIGN KEY (customer_id)
        REFERENCES customers (customer_id)
);

-- Order items: unique on (order_id, order_item_id), NOT order_id alone
CREATE TABLE order_items (
    order_id             char(32) NOT NULL,
    order_item_id        smallint NOT NULL,
    product_id           char(32) NOT NULL,
    seller_id            char(32) NOT NULL,
    shipping_limit_date  timestamp,
    price                numeric(10,2) NOT NULL,
    freight_value        numeric(10,2) NOT NULL,
    PRIMARY KEY (order_id, order_item_id),
    CONSTRAINT fk_items_order   FOREIGN KEY (order_id)   REFERENCES orders (order_id),
    CONSTRAINT fk_items_product FOREIGN KEY (product_id) REFERENCES products (product_id),
    CONSTRAINT fk_items_seller  FOREIGN KEY (seller_id)  REFERENCES sellers (seller_id)
);

-- Order payments: no single-column key, an order can have multiple payment rows
CREATE TABLE order_payments (
    order_id               char(32) NOT NULL,
    payment_sequential     smallint NOT NULL,
    payment_type           varchar(20),
    payment_installments   smallint,
    payment_value          numeric(10,2) NOT NULL,
    PRIMARY KEY (order_id, payment_sequential),
    CONSTRAINT fk_payments_order FOREIGN KEY (order_id) REFERENCES orders (order_id)
);

-- Order reviews: review_id is usually unique but check for duplicates after import
CREATE TABLE order_reviews (
    review_id                 char(32) NOT NULL,
    order_id                  char(32) NOT NULL,
    review_score              smallint,
    review_comment_title      varchar(100),
    review_comment_message    text,
    review_creation_date      timestamp,
    review_answer_timestamp   timestamp,
    CONSTRAINT fk_reviews_order FOREIGN KEY (order_id) REFERENCES orders (order_id)
);

-- Geolocation: large file, repeated zip prefixes, no natural unique key.
-- Kept separate — do NOT join directly to customers/sellers without
-- first building a deduplicated one-row-per-prefix lookup.
CREATE TABLE geolocation (
    geolocation_zip_code_prefix  varchar(5),
    geolocation_lat              double precision,
    geolocation_lng              double precision,
    geolocation_city             varchar(50),
    geolocation_state            char(2)
);

-- ---------------------------------------------------------------------
-- SECTION 2: IMPORT DATA

-- ---------------------------------------------------------------------

\copy category_translation FROM 'product_category_name_translation.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy customers            FROM 'olist_customers_dataset.csv'            WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy sellers              FROM 'olist_sellers_dataset.csv'              WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');

-- Data quality fix: products.csv contains two category names that do not
-- exist in product_category_name_translation.csv. Since products has a
-- foreign key to category_translation, the products import fails without
-- this fix. Add the two missing categories before importing products.
INSERT INTO category_translation (product_category_name, product_category_name_english)
VALUES
    ('pc_gamer', 'pc_gamer'),
    ('portateis_cozinha_e_preparadores_de_alimentos', 'portable_kitchen_and_food_preparers');

\copy products             FROM 'olist_products_dataset.csv'             WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy orders               FROM 'olist_orders_dataset.csv'               WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy order_items          FROM 'olist_order_items_dataset.csv'          WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy order_payments       FROM 'olist_order_payments_dataset.csv'       WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy order_reviews        FROM 'olist_order_reviews_dataset.csv'        WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy geolocation          FROM 'olist_geolocation_dataset.csv'          WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');

-- ---------------------------------------------------------------------
-- SECTION 3: CHECK YOUR IMPORTED DATA (guide section 4)
-- ---------------------------------------------------------------------

SELECT COUNT(*) FROM orders;
SELECT COUNT(*) FROM customers;
SELECT COUNT(*) FROM order_items;

SELECT order_status, COUNT(*)
FROM orders
GROUP BY order_status
ORDER BY COUNT(*) DESC;

SELECT payment_type, COUNT(*)
FROM order_payments
GROUP BY payment_type
ORDER BY COUNT(*) DESC;

-- Sanity check: review_id duplicates?
SELECT review_id, COUNT(*)
FROM order_reviews
GROUP BY review_id
HAVING COUNT(*) > 1;

-- =====================================================================
-- SECTION 4: SQL PRACTICE TASKS (guide section 6, tasks 12-25)
-- =====================================================================

-- 12. Total number of orders
SELECT COUNT(*) AS total_orders
FROM orders;
-- Result: 99,441 total orders

-- 13. Total customer records vs. total unique customers
SELECT
    COUNT(*)                           AS total_customer_records,
    COUNT(DISTINCT customer_unique_id) AS total_unique_customers
FROM customers;
-- Result: 99,441 total customer records; ~96,000 unique customers
-- (the gap confirms the same real shopper can hold more than one customer_id)

-- 14. Count of orders by order_status
SELECT order_status, COUNT(*) AS order_count
FROM orders
GROUP BY order_status
ORDER BY order_count DESC;
-- Result: delivered 97.02%, shipped 1.11%, remaining statuses
-- (canceled, unavailable, invoiced, processing, created, approved) make up the rest

-- 15. Total product sales value (price only, excludes freight)
SELECT SUM(price) AS total_product_sales
FROM order_items;
-- Result: 13.59M BRL

-- 16. Total freight value
SELECT SUM(freight_value) AS total_freight
FROM order_items;
-- Result: 2.25M BRL

-- 17. Top 10 product categories by sales value (English names)
SELECT
    ct.product_category_name_english AS category,
    SUM(oi.price)                    AS sales_value
FROM order_items oi
JOIN products p
    ON oi.product_id = p.product_id
JOIN category_translation ct
    ON p.product_category_name = ct.product_category_name
GROUP BY ct.product_category_name_english
ORDER BY sales_value DESC
LIMIT 10;
-- Result (top 3): health_beauty (1.26M), watches_gifts (1.04M), bed_bath_table (0.91M)

-- 18. Monthly order count
SELECT
    DATE_TRUNC('month', order_purchase_timestamp) AS order_month,
    COUNT(*)                                       AS order_count
FROM orders
GROUP BY order_month
ORDER BY order_month;
-- Result: generally upward trend in monthly order counts across 2016-2018 (see query output)

-- 19. Most frequently used payment_type
SELECT payment_type, COUNT(*) AS uses
FROM order_payments
GROUP BY payment_type
ORDER BY uses DESC
LIMIT 1;
-- Result: credit_card is the most frequently used payment type

-- 20. Payment value by payment_type
SELECT payment_type, SUM(payment_value) AS total_payment_value
FROM order_payments
GROUP BY payment_type
ORDER BY total_payment_value DESC;
-- Result: credit_card 12.54M (78.34%), boleto 2.87M (17.92%), voucher 0.38M (2.37%),
-- debit_card and not_defined make up the small remainder. Total: 16.01M

-- 21. Average review_score per product category
-- Note: an order can have multiple items/categories and reviews can repeat
-- per order, so this averages at the item-category level, not per unique review.
SELECT
    ct.product_category_name_english AS category,
    ROUND(AVG(r.review_score), 2)    AS avg_review_score
FROM order_reviews r
JOIN orders o
    ON r.order_id = o.order_id
JOIN order_items oi
    ON o.order_id = oi.order_id
JOIN products p
    ON oi.product_id = p.product_id
JOIN category_translation ct
    ON p.product_category_name = ct.product_category_name
GROUP BY ct.product_category_name_english
ORDER BY avg_review_score DESC;
-- Result: overall average across categories is consistent with the dataset-wide
-- average review score of 4.09 / 5

-- 22. Customers who placed more than one order (by customer_unique_id)
SELECT
    c.customer_unique_id,
    COUNT(DISTINCT o.order_id) AS order_count
FROM customers c
JOIN orders o
    ON c.customer_id = o.customer_id
GROUP BY c.customer_unique_id
HAVING COUNT(DISTINCT o.order_id) > 1
ORDER BY order_count DESC;
-- Result: approximately 3,000 repeat customers out of ~96,000 unique customers (~3%)

-- 23. Average delivery time (days) for delivered orders
SELECT
    ROUND(
        AVG(
            EXTRACT(EPOCH FROM (order_delivered_customer_date - order_purchase_timestamp)) / 86400.0
        ), 2
    ) AS avg_delivery_days
FROM orders
WHERE order_delivered_customer_date IS NOT NULL;
-- Result: 12.50 average days from purchase to delivery

-- 24. Orders delivered later than the estimated delivery date
SELECT COUNT(*) AS late_delivered_orders
FROM orders
WHERE order_delivered_customer_date IS NOT NULL
  AND order_delivered_customer_date > order_estimated_delivery_date;
-- Result: approximately 8,000 orders delivered later than promised

-- 25. Top 10 sellers by item sales value
SELECT
    seller_id,
    SUM(price) AS sales_value
FROM order_items
GROUP BY seller_id
ORDER BY sales_value DESC
LIMIT 10;
-- Result: top 10 sellers ranked by total item sales value (see query output for seller_ids)

