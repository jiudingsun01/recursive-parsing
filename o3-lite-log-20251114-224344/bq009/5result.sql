WITH sessions_2017 AS (
  SELECT
    trafficSource.source AS source,
    totals.totalTransactionRevenue AS revenue,
    PARSE_DATE('%Y%m%d', date) AS session_date
  FROM `bigquery-public-data.google_analytics_sample.ga_sessions_*`
  WHERE _TABLE_SUFFIX BETWEEN '20170101' AND '20171231'
),
source_totals AS (
  SELECT
    source,
    SUM(IFNULL(revenue, 0)) AS total_revenue
  FROM sessions_2017
  GROUP BY source
),
top_source AS (
  SELECT source
  FROM source_totals
  ORDER BY total_revenue DESC
  LIMIT 1
),
monthly_revenue AS (
  SELECT
    EXTRACT(MONTH FROM session_date) AS month,
    SUM(IFNULL(revenue, 0)) AS month_revenue
  FROM sessions_2017
  WHERE source = (SELECT source FROM top_source)
  GROUP BY month
)
SELECT
  (SELECT source FROM top_source)                         AS traffic_source,
  ROUND((MAX(month_revenue) - MIN(month_revenue)) / 1e12, 2) 
                                                          AS revenue_difference_millions
FROM monthly_revenue;