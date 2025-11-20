-- 1. Find the traffic source with the highest total transaction revenue in 2017.
-- 2. For that traffic source, calculate monthly total revenues.
-- 3. Return the difference (in millions, rounded to two decimals) between the
--    highest-revenue month and the lowest-revenue month in 2017.

WITH all_2017 AS (
  SELECT
    trafficSource.source                     AS source,
    date,
    IFNULL(totals.totalTransactionRevenue,0) AS txn_revenue   -- in micros
  FROM `bigquery-public-data.google_analytics_sample.ga_sessions_2017*`
),

-- Total revenue per traffic source for the whole year (in millions)
yearly_revenue AS (
  SELECT
    source,
    SUM(txn_revenue)/1e6 AS total_revenue_mn
  FROM all_2017
  GROUP BY source
),

-- The single traffic source with the highest yearly revenue
top_source AS (
  SELECT source
  FROM yearly_revenue
  ORDER BY total_revenue_mn DESC
  LIMIT 1
),

-- Monthly revenue (in millions) for that top traffic source
monthly_revenue AS (
  SELECT
    source,
    SUBSTR(date,1,6)                               AS month,   -- YYYYMM
    SUM(txn_revenue)/1e6                           AS month_revenue_mn
  FROM all_2017
  WHERE source IN (SELECT source FROM top_source)
  GROUP BY source, month
),

-- Compute max and min monthly values and their difference
diff_calc AS (
  SELECT
    source,
    MAX(month_revenue_mn) AS max_month_revenue_mn,
    MIN(month_revenue_mn) AS min_month_revenue_mn
  FROM monthly_revenue
  GROUP BY source
)

SELECT
  source                                          AS traffic_source,
  ROUND(max_month_revenue_mn - min_month_revenue_mn, 2) 
                                                  AS revenue_diff_millions
FROM diff_calc;