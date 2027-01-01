-- Project: E-Commerce RFM & Cohort Retention Analysis
-- File: sql/03_cohort_retention.sql
-- Purpose: Monthly cohort retention, Month 0 through Month 6.

USE ecommerce_analytics;

-- ---------------------------------------------------------------------------
-- 1. Readable query: cohort size, active customers and retention per index.
--    Run this version when you want to inspect intermediate numbers.
-- ---------------------------------------------------------------------------
WITH first_purchase AS (
    SELECT
        customer_id,
        DATE_FORMAT(MIN(order_date), '%Y-%m-01') AS cohort_month
    FROM orders_clean
    GROUP BY customer_id
),
customer_activity AS (
    SELECT
        o.customer_id,
        f.cohort_month,
        DATE_FORMAT(o.order_date, '%Y-%m-01')                       AS activity_month,
        TIMESTAMPDIFF(MONTH, f.cohort_month,
                      DATE_FORMAT(o.order_date, '%Y-%m-01'))        AS cohort_index
    FROM orders_clean o
    JOIN first_purchase f ON f.customer_id = o.customer_id
),
cohort_size AS (
    SELECT cohort_month, COUNT(DISTINCT customer_id) AS cohort_customers
    FROM first_purchase
    GROUP BY cohort_month
),
retention AS (
    SELECT
        a.cohort_month,
        a.cohort_index,
        COUNT(DISTINCT a.customer_id) AS active_customers
    FROM customer_activity a
    GROUP BY a.cohort_month, a.cohort_index
)
SELECT
    r.cohort_month,
    cs.cohort_customers,
    r.cohort_index,
    r.active_customers,
    ROUND(100 * r.active_customers / cs.cohort_customers, 2) AS retention_pct
FROM retention r
JOIN cohort_size cs ON cs.cohort_month = r.cohort_month
WHERE r.cohort_index BETWEEN 0 AND 6
ORDER BY r.cohort_month, r.cohort_index;

-- ---------------------------------------------------------------------------
-- 2. Reusable view: one row per cohort with Month 1-6 retention rates.
--    MySQL does not allow a WITH clause inside a view definition, so the
--    CTEs above are expressed as derived tables here.
-- ---------------------------------------------------------------------------
DROP VIEW IF EXISTS vw_cohort_retention;

CREATE VIEW vw_cohort_retention AS
SELECT
    t.cohort_month,
    t.cohort_customers,
    ROUND(100 * t.m0 / t.cohort_customers, 2) AS month_0,
    ROUND(100 * t.m1 / t.cohort_customers, 2) AS month_1,
    ROUND(100 * t.m2 / t.cohort_customers, 2) AS month_2,
    ROUND(100 * t.m3 / t.cohort_customers, 2) AS month_3,
    ROUND(100 * t.m4 / t.cohort_customers, 2) AS month_4,
    ROUND(100 * t.m5 / t.cohort_customers, 2) AS month_5,
    ROUND(100 * t.m6 / t.cohort_customers, 2) AS month_6
FROM (
    SELECT
        s.cohort_month,
        s.cohort_customers,
        MAX(CASE WHEN r.cohort_index = 0 THEN r.active_customers ELSE 0 END) AS m0,
        MAX(CASE WHEN r.cohort_index = 1 THEN r.active_customers ELSE 0 END) AS m1,
        MAX(CASE WHEN r.cohort_index = 2 THEN r.active_customers ELSE 0 END) AS m2,
        MAX(CASE WHEN r.cohort_index = 3 THEN r.active_customers ELSE 0 END) AS m3,
        MAX(CASE WHEN r.cohort_index = 4 THEN r.active_customers ELSE 0 END) AS m4,
        MAX(CASE WHEN r.cohort_index = 5 THEN r.active_customers ELSE 0 END) AS m5,
        MAX(CASE WHEN r.cohort_index = 6 THEN r.active_customers ELSE 0 END) AS m6
    FROM (
        SELECT f.cohort_month, COUNT(DISTINCT f.customer_id) AS cohort_customers
        FROM (
            SELECT customer_id,
                   DATE_FORMAT(MIN(order_date), '%Y-%m-01') AS cohort_month
            FROM orders_clean
            GROUP BY customer_id
        ) f
        GROUP BY f.cohort_month
    ) s
    LEFT JOIN (
        SELECT
            fp.cohort_month,
            TIMESTAMPDIFF(MONTH, fp.cohort_month,
                          DATE_FORMAT(o.order_date, '%Y-%m-01')) AS cohort_index,
            COUNT(DISTINCT o.customer_id) AS active_customers
        FROM orders_clean o
        JOIN (
            SELECT customer_id,
                   DATE_FORMAT(MIN(order_date), '%Y-%m-01') AS cohort_month
            FROM orders_clean
            GROUP BY customer_id
        ) fp ON fp.customer_id = o.customer_id
        GROUP BY fp.cohort_month,
                 TIMESTAMPDIFF(MONTH, fp.cohort_month,
                               DATE_FORMAT(o.order_date, '%Y-%m-01'))
    ) r ON r.cohort_month = s.cohort_month
    GROUP BY s.cohort_month, s.cohort_customers
) t
ORDER BY t.cohort_month;

SELECT * FROM vw_cohort_retention;

-- Optional: average retention curve across all cohorts, weighted by cohort size.
SELECT
    'Month 1' AS period,
    ROUND(SUM(month_1 * cohort_customers) / SUM(cohort_customers), 2) AS weighted_retention
FROM vw_cohort_retention WHERE month_1 IS NOT NULL
UNION ALL SELECT 'Month 2', ROUND(SUM(month_2 * cohort_customers) / SUM(cohort_customers), 2)
FROM vw_cohort_retention WHERE month_2 IS NOT NULL
UNION ALL SELECT 'Month 3', ROUND(SUM(month_3 * cohort_customers) / SUM(cohort_customers), 2)
FROM vw_cohort_retention WHERE month_3 IS NOT NULL
UNION ALL SELECT 'Month 4', ROUND(SUM(month_4 * cohort_customers) / SUM(cohort_customers), 2)
FROM vw_cohort_retention WHERE month_4 IS NOT NULL
UNION ALL SELECT 'Month 5', ROUND(SUM(month_5 * cohort_customers) / SUM(cohort_customers), 2)
FROM vw_cohort_retention WHERE month_5 IS NOT NULL
UNION ALL SELECT 'Month 6', ROUND(SUM(month_6 * cohort_customers) / SUM(cohort_customers), 2)
FROM vw_cohort_retention WHERE month_6 IS NOT NULL;
