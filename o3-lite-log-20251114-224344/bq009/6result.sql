WITH sessions AS (
  -- keep only 2017 sessions that have transaction revenue
  SELECT
    trafficSource.source                   AS traffic_source,
    totals.totalTransactionRevenue         AS revenue_micro,
    PARSE_DATE('%Y%m%d', _TABLE_SUFFIX)    AS session_date
  FROM `bigquery-public-data.google_analytics_sample.ga_sessions_2017*`
  WHERE _TABLE_SUFFIX BETWEEN '20170101' AND '20171231'
    AND totals.totalTransactionRevenue IS NOT NULL
),
-- find the traffic source with the highest total revenue in 2017
top_source AS (
  SELECT
    traffic_source
  FROM (
    SELECT
      traffic_source,
      SUM(revenue_micro) AS total_rev_micro
    FROM sessions
    GROUP BY traffic_source
    ORDER BY total_rev_micro DESC
    LIMIT 1
  )
),
-- monthly revenue (in micro-units) for that top traffic source
monthly_revenue AS (
  SELECT
    FORMAT_DATE('%Y-%m', session_date) AS year_month,
    SUM(revenue_micro)                 AS month_rev_micro
  FROM sessions
  WHERE traffic_source = (SELECT traffic_source FROM top_source)
  GROUP BY year_month
)
SELECT
  (SELECT traffic_source FROM top_source)                                          AS traffic_source_with_max_revenue_2017,
  ROUND( (MAX(month_rev_micro) - MIN(month_rev_micro)) / 1e6 , 2)                  AS difference_between_max_min_monthly_revenue_millions
FROM monthly_revenue;