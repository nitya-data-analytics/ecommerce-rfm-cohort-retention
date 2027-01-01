-- Project: E-Commerce RFM & Cohort Retention Analysis
-- File: sql/01_create_tables.sql
-- Purpose: Create the analytics database and the raw staging table that mirrors the source CSV.

CREATE DATABASE IF NOT EXISTS ecommerce_analytics
  DEFAULT CHARACTER SET utf8mb4
  DEFAULT COLLATE utf8mb4_0900_ai_ci;

USE ecommerce_analytics;

DROP TABLE IF EXISTS orders_raw;

CREATE TABLE orders_raw (
    invoice_no    VARCHAR(20)    NULL,
    stock_code    VARCHAR(20)    NULL,
    description   VARCHAR(255)   NULL,
    quantity      INT            NULL,
    invoice_date  VARCHAR(32)    NULL,   -- loaded as text, converted in 02_data_cleaning.sql
    unit_price    DECIMAL(10,4)  NULL,
    customer_id   VARCHAR(20)    NULL,   -- text so blank cells load as NULL, not 0
    country       VARCHAR(100)   NULL
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------------
-- Load the UCI Online Retail CSV.
-- Adjust the path to wherever you saved /data/raw/online_retail.csv.
-- Requires: SET GLOBAL local_infile = 1;  and a client started with --local-infile=1
-- If LOCAL INFILE is disabled on your server, use MySQL Workbench's
-- Table Data Import Wizard on orders_raw instead (map columns in the same order).
-- ---------------------------------------------------------------------------
LOAD DATA LOCAL INFILE '/absolute/path/to/data/raw/online_retail.csv'
INTO TABLE orders_raw
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','
       OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 ROWS
(invoice_no, stock_code, description, quantity, invoice_date, unit_price, customer_id, country);

-- Sanity check: row count should match the CSV data rows.
SELECT COUNT(*) AS raw_rows FROM orders_raw;
