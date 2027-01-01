-- Project: E-Commerce RFM & Cohort Retention Analysis
-- File: sql/04_rfm_segmentation.sql
-- Purpose: Recency / Frequency / Monetary scoring and customer segment labels.

USE ecommerce_analytics;

-- ---------------------------------------------------------------------------
-- 1. Readable query with CTEs (inspect the raw RFM numbers first).
-- ---------------------------------------------------------------------------
WITH snapshot AS (
    SELECT DATE_ADD(MAX(order_date), INTERVAL 1 DAY) AS snapshot_date
    FROM orders_clean
),
rfm_base AS (
    SELECT
        o.customer_id,
        DATEDIFF(s.snapshot_date, MAX(o.order_date)) AS recency_days,
        COUNT(DISTINCT o.order_id)                   AS frequency,
        ROUND(SUM(o.total_amount), 2)                AS monetary,
        MIN(o.order_date)                            AS first_order_date,
        MAX(o.order_date)                            AS last_order_date
    FROM orders_clean o
    CROSS JOIN snapshot s
    GROUP BY o.customer_id, s.snapshot_date
),
rfm_scored AS (
    SELECT
        b.*,
        -- Recency: fewer days since last order = better score, hence DESC ordering
        NTILE(5) OVER (ORDER BY b.recency_days DESC) AS r_score,
        NTILE(5) OVER (ORDER BY b.frequency ASC)     AS f_score,
        NTILE(5) OVER (ORDER BY b.monetary ASC)      AS m_score
    FROM rfm_base b
)
SELECT
    customer_id,
    recency_days,
    frequency,
    monetary,
    r_score,
    f_score,
    m_score,
    (r_score + f_score + m_score) AS rfm_total,
    CASE
        WHEN r_score >= 4 AND f_score >= 4 AND m_score >= 4 THEN 'Champions'
        WHEN r_score >= 4 AND f_score >= 3                  THEN 'Loyal'
        WHEN r_score >= 4 AND f_score <= 2                  THEN 'Potential Loyalists'
        WHEN r_score <= 2 AND f_score >= 3                  THEN 'At-Risk'
        WHEN r_score <= 2 AND f_score <= 2                  THEN 'Hibernating'
        ELSE 'Needs Attention'
    END AS segment
FROM rfm_scored
ORDER BY monetary DESC;

-- ---------------------------------------------------------------------------
-- 2. Reusable view for Excel / BI consumption.
-- ---------------------------------------------------------------------------
DROP VIEW IF EXISTS vw_rfm_segments;

CREATE VIEW vw_rfm_segments AS
SELECT
    s.customer_id,
    s.recency_days,
    s.frequency,
    s.monetary,
    s.first_order_date,
    s.last_order_date,
    s.r_score,
    s.f_score,
    s.m_score,
    (s.r_score + s.f_score + s.m_score) AS rfm_total,
    CASE
        WHEN s.r_score >= 4 AND s.f_score >= 4 AND s.m_score >= 4 THEN 'Champions'
        WHEN s.r_score >= 4 AND s.f_score >= 3                  THEN 'Loyal'
        WHEN s.r_score >= 4 AND s.f_score <= 2                  THEN 'Potential Loyalists'
        WHEN s.r_score <= 2 AND s.f_score >= 3                  THEN 'At-Risk'
        WHEN s.r_score <= 2 AND s.f_score <= 2                  THEN 'Hibernating'
        ELSE 'Needs Attention'
    END AS segment
FROM (
    SELECT
        b.customer_id,
        b.recency_days,
        b.frequency,
        b.monetary,
        b.first_order_date,
        b.last_order_date,
        NTILE(5) OVER (ORDER BY b.recency_days DESC) AS r_score,
        NTILE(5) OVER (ORDER BY b.frequency ASC)     AS f_score,
        NTILE(5) OVER (ORDER BY b.monetary ASC)      AS m_score
    FROM (
        SELECT
            o.customer_id,
            DATEDIFF(
                (SELECT DATE_ADD(MAX(o2.order_date), INTERVAL 1 DAY) FROM orders_clean o2),
                MAX(o.order_date)
            )                          AS recency_days,
            COUNT(DISTINCT o.order_id) AS frequency,
            ROUND(SUM(o.total_amount), 2) AS monetary,
            MIN(o.order_date)          AS first_order_date,
            MAX(o.order_date)          AS last_order_date
        FROM orders_clean o
        GROUP BY o.customer_id
    ) b
) s;

-- Segment summary for the Excel pivot table.
SELECT
    segment,
    COUNT(*)                          AS customers,
    ROUND(SUM(monetary), 2)           AS total_revenue,
    ROUND(AVG(monetary), 2)           AS avg_customer_value,
    ROUND(AVG(frequency), 1)          AS avg_orders,
    ROUND(AVG(recency_days), 0)       AS avg_days_since_last_order,
    ROUND(100 * COUNT(*) / (SELECT COUNT(*) FROM vw_rfm_segments), 1) AS pct_of_customers,
    ROUND(100 * SUM(monetary) / (SELECT SUM(monetary) FROM vw_rfm_segments), 1) AS pct_of_revenue
FROM vw_rfm_segments
GROUP BY segment
ORDER BY total_revenue DESC;
