-- 1H-2017 : identify the traffic source with the largest total product-level revenue
-- and report, for that source only, the maximum daily, weekly and monthly revenues
-- (all revenues are converted from micro-units to “millions” by dividing by 1 000 000)

WITH product_revenue AS (          -- revenue per traffic source and calendar day
  SELECT
    s.trafficSource.source                    AS traffic_source,
    PARSE_DATE('%Y%m%d', s.date)              AS session_date,
    SUM(IFNULL(p.productRevenue,0)) / 1e6     AS revenue_millions          -- micro-units → millions
  FROM `bigquery-public-data.google_analytics_sample.ga_sessions_2017*` AS s
  CROSS JOIN UNNEST(s.hits)     AS h
  CROSS JOIN UNNEST(h.product)  AS p
  WHERE _TABLE_SUFFIX BETWEEN '20170101' AND '20170630'                    -- 1 Jan – 30 Jun 2017
  GROUP BY traffic_source, session_date
),
top_source AS (                   -- traffic source with highest total revenue
  SELECT
    traffic_source
  FROM product_revenue
  GROUP BY traffic_source
  ORDER BY SUM(revenue_millions) DESC
  LIMIT 1
),
daily_max AS (                    -- max single-day revenue for the top source
  SELECT
    MAX(revenue_millions) AS max_daily_revenue_mn
  FROM product_revenue
  WHERE traffic_source = (SELECT traffic_source FROM top_source)
),
weekly_revenue AS (               -- weekly revenue for the top source
  SELECT
    traffic_source,
    EXTRACT(ISOWEEK FROM session_date) AS iso_week,
    EXTRACT(YEAR FROM session_date)    AS iso_year,
    SUM(revenue_millions)              AS week_revenue_mn
  FROM product_revenue
  WHERE traffic_source = (SELECT traffic_source FROM top_source)
  GROUP BY traffic_source, iso_year, iso_week
),
weekly_max AS (                   -- max weekly revenue
  SELECT MAX(week_revenue_mn) AS max_weekly_revenue_mn FROM weekly_revenue
),
monthly_revenue AS (              -- monthly revenue for the top source
  SELECT
    traffic_source,
    FORMAT_DATE('%Y-%m', session_date) AS ym,
    SUM(revenue_millions)             AS month_revenue_mn
  FROM product_revenue
  WHERE traffic_source = (SELECT traffic_source FROM top_source)
  GROUP BY traffic_source, ym
),
monthly_max AS (                  -- max monthly revenue
  SELECT MAX(month_revenue_mn) AS max_monthly_revenue_mn FROM monthly_revenue
)

SELECT
  (SELECT traffic_source        FROM top_source)       AS top_traffic_source,
  (SELECT max_daily_revenue_mn  FROM daily_max)        AS max_daily_revenue_millions,
  (SELECT max_weekly_revenue_mn FROM weekly_max)       AS max_weekly_revenue_millions,
  (SELECT max_monthly_revenue_mn FROM monthly_max)     AS max_monthly_revenue_millions;