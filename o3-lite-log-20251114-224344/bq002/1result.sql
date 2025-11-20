WITH base AS (
  -- sessions in 1H-2017 that generated revenue
  SELECT
    PARSE_DATE('%Y%m%d', _TABLE_SUFFIX)                         AS session_date,
    trafficSource.source                                        AS traffic_source,
    SAFE_DIVIDE(totals.totalTransactionRevenue, 1e12)           AS revenue_million   -- micro-units → millions
  FROM `bigquery-public-data.google_analytics_sample.ga_sessions_2017*`
  WHERE _TABLE_SUFFIX BETWEEN '20170101' AND '20170630'         -- 1st half of 2017
    AND totals.totalTransactionRevenue IS NOT NULL              -- keep only revenue sessions
),

-- total revenue by traffic source
source_totals AS (
  SELECT
    traffic_source,
    SUM(revenue_million) AS total_revenue_million
  FROM base
  GROUP BY traffic_source
  ORDER BY total_revenue_million DESC
  LIMIT 1                           -- top-performing source
),

-- data for the top source only
top_source_data AS (
  SELECT
    b.session_date,
    b.revenue_million
  FROM base AS b
  JOIN source_totals AS t
  ON b.traffic_source = t.traffic_source
),

-- aggregate by day / week / month
daily AS (
  SELECT
    session_date,
    SUM(revenue_million) AS daily_rev
  FROM top_source_data
  GROUP BY session_date
),
weekly AS (
  SELECT
    FORMAT_DATE('%G-W%V', session_date) AS iso_week,
    SUM(revenue_million)                AS weekly_rev
  FROM top_source_data
  GROUP BY iso_week
),
monthly AS (
  SELECT
    FORMAT_DATE('%Y-%m', session_date) AS month,
    SUM(revenue_million)               AS monthly_rev
  FROM top_source_data
  GROUP BY month
)

SELECT
  (SELECT traffic_source FROM source_totals)          AS top_traffic_source,
  ROUND((SELECT MAX(daily_rev)   FROM daily  ), 4)    AS max_daily_revenue_millions,
  ROUND((SELECT MAX(weekly_rev)  FROM weekly ), 4)    AS max_weekly_revenue_millions,
  ROUND((SELECT MAX(monthly_rev) FROM monthly), 4)    AS max_monthly_revenue_millions;