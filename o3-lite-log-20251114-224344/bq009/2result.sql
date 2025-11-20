-- 1.  Gather 2017 sessions and keep only those with transaction revenue
WITH session_data AS (
  SELECT
    trafficSource.source                     AS traffic_source,
    totals.totalTransactionRevenue / 1e6     AS revenue_million,          -- convert to millions
    PARSE_DATE('%Y%m%d', date)               AS session_date
  FROM `bigquery-public-data.google_analytics_sample.ga_sessions_2017*`
  WHERE totals.totalTransactionRevenue IS NOT NULL                        -- keep sessions with revenue
),

-- 2.  Aggregate revenue by traffic source and month (YYYY-MM)
monthly_rev AS (
  SELECT
    traffic_source,
    FORMAT_DATE('%Y-%m', session_date)       AS month,
    SUM(revenue_million)                     AS month_revenue
  FROM session_data
  GROUP BY traffic_source, month
),

-- 3.  For each traffic source, compute total, max-month, and min-month revenue
source_summary AS (
  SELECT
    traffic_source,
    SUM(month_revenue)                       AS total_revenue,
    MAX(month_revenue)                       AS max_month_revenue,
    MIN(month_revenue)                       AS min_month_revenue
  FROM monthly_rev
  GROUP BY traffic_source
),

-- 4.  Pick the traffic source with the highest total revenue
top_source AS (
  SELECT
    traffic_source,
    total_revenue,
    max_month_revenue,
    min_month_revenue
  FROM source_summary
  ORDER BY total_revenue DESC
  LIMIT 1
)

-- 5.  Return the required result
SELECT
  traffic_source,
  ROUND(max_month_revenue - min_month_revenue, 2) AS difference_in_millions
FROM top_source;