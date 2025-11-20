WITH sessions AS (               -- 1.  Sessions of year 2017
  SELECT
      trafficSource.source                    AS source ,
      totals.totalTransactionRevenue          AS revenue_micro ,
      PARSE_DATE('%Y%m%d', `date`)            AS session_date
  FROM `bigquery-public-data.google_analytics_sample.ga_sessions_2017*`
),

/* 2.  Total revenue per traffic source (micro-units) */
revenue_per_source AS (
  SELECT
      source ,
      SUM(IFNULL(revenue_micro ,0)) AS total_revenue_micro
  FROM sessions
  GROUP BY source
),

/* 3.  The traffic source with the largest 2017 revenue */
top_source AS (
  SELECT source
  FROM revenue_per_source
  ORDER BY total_revenue_micro DESC
  LIMIT 1
),

/* 4.  Monthly revenue for that traffic source (micro-units) */
monthly_revenue AS (
  SELECT
      FORMAT_DATE('%Y-%m', session_date)          AS month ,
      SUM(IFNULL(revenue_micro ,0))               AS month_revenue_micro
  FROM sessions
  WHERE source = (SELECT source FROM top_source)
  GROUP BY month
)

/* 5.  Final result: traffic source and difference between highest & lowest month (in millions) */
SELECT
    (SELECT source FROM top_source)                                          AS traffic_source ,
    ROUND( (MAX(month_revenue_micro) - MIN(month_revenue_micro)) / 1e12 , 2) AS difference_in_millions
FROM monthly_revenue;