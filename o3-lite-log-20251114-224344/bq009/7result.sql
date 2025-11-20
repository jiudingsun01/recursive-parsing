WITH yearly_revenue AS (
  -- 1.  Total 2017 revenue by traffic source
  SELECT
    trafficSource.source                      AS source,
    SUM(totals.totalTransactionRevenue)       AS total_revenue
  FROM `bigquery-public-data.google_analytics_sample.ga_sessions_2017*`
  WHERE totals.totalTransactionRevenue IS NOT NULL
  GROUP BY source
),
top_source AS (
  -- 2.  Identify the traffic source with the highest total revenue
  SELECT source
  FROM yearly_revenue
  ORDER BY total_revenue DESC
  LIMIT 1
),
monthly_revenue AS (
  -- 3.  Monthly revenue for that top traffic source
  SELECT
    SUBSTR(date, 1, 6)                        AS year_month,   -- YYYYMM
    SUM(totals.totalTransactionRevenue)       AS monthly_revenue
  FROM `bigquery-public-data.google_analytics_sample.ga_sessions_2017*`
  JOIN top_source
    ON trafficSource.source = top_source.source
  WHERE totals.totalTransactionRevenue IS NOT NULL
  GROUP BY year_month
)

-- 4.  Compute difference between highest and lowest monthly revenue (in millions)
SELECT
  (SELECT source FROM top_source)                                   AS traffic_source,
  ROUND((MAX(mr.monthly_revenue) - MIN(mr.monthly_revenue)) / 1e12, 2) AS revenue_diff_millions
FROM monthly_revenue AS mr;