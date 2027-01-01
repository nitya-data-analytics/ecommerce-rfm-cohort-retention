-- Project: E-Commerce RFM & Cohort Retention Analysis
-- File: sql/02_data_cleaning.sql
-- Purpose: Convert types, remove unusable rows, and build the analysis-ready table.

USE ecommerce_analytics;

DROP TABLE IF EXISTS orders_clean;

CREATE TABLE orders_clean (
    order_id      VARCHAR(20)   NOT NULL,
    stock_code    VARCHAR(20)   NOT NULL,
    description   VARCHAR(255)  NULL,
    quantity      INT           NOT NULL,
    unit_price    DECIMAL(10,4) NOT NULL,
    total_amount  DECIMAL(12,2) NOT NULL,
    order_date    DATE          NOT NULL,
    order_ts      DATETIME      NOT NULL,
    customer_id   INT           NOT NULL,
    country       VARCHAR(100)  NULL,
    PRIMARY KEY (order_id, stock_code, order_ts)
) ENGINE = InnoDB;

INSERT INTO orders_clean (
    order_id, stock_code, description, quantity, unit_price,
    total_amount, order_date, order_ts, customer_id, country
)
SELECT
    TRIM(r.invoice_no)                                              AS order_id,
    TRIM(r.stock_code)                                              AS stock_code,
    NULLIF(TRIM(r.description), '')                                 AS description,
    r.quantity                                                      AS quantity,
    r.unit_price                                                    AS unit_price,
    ROUND(r.quantity * r.unit_price, 2)                             AS total_amount,
    DATE(STR_TO_DATE(r.invoice_date, '%m/%d/%Y %H:%i'))             AS order_date,
    STR_TO_DATE(r.invoice_date, '%m/%d/%Y %H:%i')                   AS order_ts,
    CAST(r.customer_id AS UNSIGNED)                                 AS customer_id,
    NULLIF(TRIM(r.country), '')                                     AS country
FROM orders_raw r
WHERE
    -- 1. Drop rows with no customer identifier (cannot be attributed to a cohort)
    r.customer_id IS NOT NULL
    AND TRIM(r.customer_id) <> ''
    -- 2. Drop cancellations (invoice numbers starting with C) and non-positive quantities
    AND r.invoice_no NOT LIKE 'C%'
    AND r.quantity > 0
    -- 3. Drop free / invalid pricing
    AND r.unit_price > 0
    -- 4. Guard the date parse
    AND STR_TO_DATE(r.invoice_date, '%m/%d/%Y %H:%i') IS NOT NULL;

-- Duplicate guard for the composite key chosen above.
DELETE c FROM orders_clean c
JOIN orders_clean d
  ON  c.order_id = d.order_id
  AND c.stock_code = d.stock_code
  AND c.order_ts = d.order_ts
  AND c.quantity = d.quantity
  AND c.unit_price = d.unit_price
  AND c.country <=> d.country
  AND c.description <=> d.description
  AND c.customer_id > d.customer_id;

-- Reconciliation: raw vs clean row counts and excluded totals.
SELECT
    (SELECT COUNT(*) FROM orders_raw)                              AS raw_rows,
    (SELECT COUNT(*) FROM orders_clean)                            AS clean_rows,
    (SELECT COUNT(*) FROM orders_raw WHERE customer_id IS NULL
        OR TRIM(customer_id) = '')                                 AS dropped_missing_customer,
    (SELECT COUNT(*) FROM orders_raw WHERE quantity <= 0)          AS dropped_nonpositive_qty,
    (SELECT COUNT(*) FROM orders_raw WHERE unit_price <= 0)        AS dropped_nonpositive_price,
    (SELECT COUNT(*) FROM orders_raw WHERE invoice_no LIKE 'C%')   AS dropped_cancellations;

-- Shape check used later in the cohort and RFM work.
SELECT
    COUNT(*)                        AS rows_clean,
    COUNT(DISTINCT customer_id)     AS customers,
    COUNT(DISTINCT order_id)        AS orders,
    MIN(order_date)                 AS first_order,
    MAX(order_date)                 AS last_order,
    ROUND(SUM(total_amount), 2)     AS total_revenue
FROM orders_clean;
