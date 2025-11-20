-- 1) pick every 2017 daily table with the wildcard ga_sessions_2017*
-- 2) find the trafficSource.source that generates the greatest totalTransactionRevenue in 2017
-- 3) for that top-revenue source, aggregate revenue by month (YYYYMM)
-- 4) compute the gap between its highest-revenue month and lowest-revenue month
-- 5) express that gap in “millions”, i.e. divide micro-units by 1 000 000 000 000 (10^12)
--    (GA stores revenue in micro-units: $1.00 → 1 000 000)

WITH sessions2017 AS (
  SELECT
    trafficSource.source                AS source,
    totals.totalTransactionRevenue      AS revenue_micro,
    SUBSTR(date,1,6)                    AS year_month           -- e.g. 201701
  FROM `bigquery-public-data.google_analytics_sample.ga_sessions_2017*`
  WHERE totals.totalTransactionRevenue IS NOT NULL
),

-- total revenue per traffic source in 2017
source_totals AS (
  SELECT
    source,
    SUM(revenue_micro) AS total_revenue_micro
  FROM sessions2017
  GROUP BY source
),

-- identify the single traffic source with the highest total revenue
top_source AS (
  SELECT source
  FROM   source_totals
  ORDER BY total_revenue_micro DESC
  LIMIT 1
),

-- monthly revenue (still in micro-units) for that top source
monthly_rev AS (
  SELECT
    s.year_month,
    SUM(s.revenue_micro) AS monthly_revenue_micro
  FROM   sessions2017 AS s
  JOIN   top_source    AS t
    ON   s.source = t.source
  GROUP  BY year_month
),

-- highest and lowest monthly revenues for the top source
extremes AS (
  SELECT
    (SELECT source FROM top_source)                             AS traffic_source,
    MAX(monthly_revenue_micro) AS max_month_micro,
    MIN(monthly_revenue_micro) AS min_month_micro
  FROM monthly_rev
)

SELECT
  traffic_source,
  ROUND( (max_month_micro - min_month_micro) / 1e12 , 2) AS difference_in_millions
FROM   extremes;