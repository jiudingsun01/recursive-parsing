WITH sessions AS (
  -- 1. Load April-July 2017 sessions and derive helper flags
  SELECT
    FORMAT_DATE(
      '%Y-%m',
      PARSE_DATE('%Y%m%d', CONCAT('2017', _TABLE_SUFFIX))            -- turn suffix (e.g., 0401) into full date
    )                                                AS month,
    fullVisitorId,
    IFNULL(totals.pageviews, 0)                      AS pageviews,
    totals.transactions                              AS transactions,
    -- does the session contain at least one product record with non-NULL revenue?
    EXISTS (
      SELECT 1
      FROM UNNEST(hits) AS h
      JOIN UNNEST(h.product) AS p
      WHERE p.productRevenue IS NOT NULL
    )                                                AS has_product_revenue
  FROM `bigquery-public-data.google_analytics_sample.ga_sessions_2017*`
  WHERE _TABLE_SUFFIX BETWEEN '0401' AND '0731'                       -- 2017-04-01 … 2017-07-31
),

classified_sessions AS (
  -- 2. Classify sessions
  SELECT
    month,
    fullVisitorId,
    pageviews,
    CASE
      WHEN transactions >= 1 AND has_product_revenue          THEN 'purchase'
      WHEN transactions IS NULL AND NOT has_product_revenue   THEN 'non_purchase'
      ELSE 'other'
    END                                                        AS session_type
  FROM sessions
),

visitor_monthly_views AS (
  -- 3. Aggregate pageviews per visitor, per month, per group
  SELECT
    month,
    session_type,
    fullVisitorId,
    SUM(pageviews) AS visitor_pageviews
  FROM classified_sessions
  WHERE session_type IN ('purchase', 'non_purchase')
  GROUP BY
    month, session_type, fullVisitorId
)

-- 4. Compute average pageviews per visitor for each group by month
SELECT
  month,
  session_type,
  ROUND(AVG(visitor_pageviews), 4) AS avg_pageviews_per_visitor
FROM visitor_monthly_views
GROUP BY
  month,
  session_type
ORDER BY
  month,
  session_type;