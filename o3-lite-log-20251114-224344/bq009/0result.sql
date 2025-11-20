WITH sessions AS (
  -- take all 2017 session rows that have transaction revenue
  SELECT
    trafficSource.source                                         AS traffic_source,
    totals.totalTransactionRevenue                                AS revenue_micro,
    PARSE_DATE('%Y%m%d', date)                                   AS session_date
  FROM `bigquery-public-data.google_analytics_sample.ga_sessions_*`
  WHERE _TABLE_SUFFIX BETWEEN '20170101' AND '20171231'
    AND totals.totalTransactionRevenue IS NOT NULL
),
-- total revenue in 2017 by traffic source
yearly_totals AS (
  SELECT
    traffic_source,
    SUM(revenue_micro) AS total_revenue_micro
  FROM sessions
  GROUP BY traffic_source
),
-- the traffic source with the highest total revenue
best_source AS (
  SELECT traffic_source
  FROM yearly_totals
  ORDER BY total_revenue_micro DESC
  LIMIT 1
),
-- monthly revenue for that best traffic source
monthly_revenue AS (
  SELECT
    FORMAT_DATE('%Y-%m', session_date)                      AS month,
    SUM(revenue_micro)                                      AS month_revenue_micro
  FROM sessions
  WHERE traffic_source = (SELECT traffic_source FROM best_source)
  GROUP BY month
),
-- find max and min monthly totals and their difference
diff AS (
  SELECT
    (MAX(month_revenue_micro) - MIN(month_revenue_micro)) / 1e6 AS diff_millions,
    (SELECT traffic_source FROM best_source)                    AS traffic_source
  FROM monthly_revenue
)

SELECT
  traffic_source,
  ROUND(diff_millions, 2) AS difference_between_highest_and_lowest_month_in_millions
FROM diff;