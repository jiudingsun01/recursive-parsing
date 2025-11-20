-- 1st half of 2017 (2017-01-01 to 2017-06-30)  
-- Top traffic-source by total product revenue and its
-- maximum daily, weekly and monthly product revenue (values in millions)

WITH product_revenue AS (
  -- explode hits and product arrays and keep only rows with productRevenue
  SELECT
    s.trafficSource.source                       AS traffic_source ,      -- traffic source
    s.date                                       AS session_date ,        -- YYYYMMDD (STRING)
    SAFE_CAST(p.productRevenue AS INT64)         AS product_rev_micro     -- revenue in micro-units
  FROM `bigquery-public-data.google_analytics_sample.ga_sessions_2017*` AS s
  CROSS JOIN UNNEST(s.hits)    AS h
  CROSS JOIN UNNEST(h.product) AS p
  WHERE _TABLE_SUFFIX BETWEEN '20170101' AND '20170630'
    AND p.productRevenue IS NOT NULL
),
-- find the source with the highest total product revenue
top_source AS (
  SELECT
    traffic_source
  FROM (
    SELECT
      traffic_source,
      SUM(product_rev_micro) AS total_rev_micro
    FROM product_revenue
    GROUP BY traffic_source
    ORDER BY total_rev_micro DESC
    LIMIT 1
  )
),
-- keep only rows that belong to that top source
top_revenue AS (
  SELECT pr.*
  FROM product_revenue pr
  JOIN top_source ts
  USING (traffic_source)
),
-- aggregate by day
daily_rev AS (
  SELECT
    session_date,
    SUM(product_rev_micro) AS daily_rev_micro
  FROM top_revenue
  GROUP BY session_date
),
-- aggregate by ISO week (weeks start on Monday)
weekly_rev AS (
  SELECT
    DATE_TRUNC(PARSE_DATE('%Y%m%d', session_date), WEEK(MONDAY)) AS week_start,
    SUM(product_rev_micro)                                       AS weekly_rev_micro
  FROM top_revenue
  GROUP BY week_start
),
-- aggregate by calendar month
monthly_rev AS (
  SELECT
    SUBSTR(session_date,1,6) AS month,      -- YYYYMM
    SUM(product_rev_micro)   AS monthly_rev_micro
  FROM top_revenue
  GROUP BY month
)

SELECT
  (SELECT traffic_source FROM top_source)                             AS traffic_source,
  ROUND((SELECT MAX(daily_rev_micro)   FROM daily_rev)   / 1e6, 4)    AS max_daily_revenue_millions,
  ROUND((SELECT MAX(weekly_rev_micro)  FROM weekly_rev)  / 1e6, 4)    AS max_weekly_revenue_millions,
  ROUND((SELECT MAX(monthly_rev_micro) FROM monthly_rev) / 1e6, 4)    AS max_monthly_revenue_millions
;