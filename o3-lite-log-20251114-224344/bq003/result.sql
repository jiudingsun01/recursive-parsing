-- Average pageviews per visitor for purchase vs. non-purchase sessions
-- between 1-Apr-2017 and 31-Jul-2017
WITH sessions AS (
  SELECT
    SUBSTR(date,1,6)                                                AS month,          -- YYYYMM
    fullVisitorId,
    IFNULL(totals.pageviews,0)                                      AS pageviews,
    totals.transactions                                             AS transactions,
    -- does this session have at least one product with revenue?
    EXISTS (
      SELECT 1
      FROM UNNEST(hits)   AS h
      LEFT JOIN UNNEST(h.product) AS p ON TRUE
      WHERE p.productRevenue IS NOT NULL
    )                                                              AS has_product_revenue
  FROM `bigquery-public-data.google_analytics_sample.ga_sessions_2017*`
  WHERE _TABLE_SUFFIX BETWEEN '0401' AND '0731'     -- 2017-04-01 … 2017-07-31
),

classified_sessions AS (
  SELECT
    month,
    fullVisitorId,
    pageviews,
    CASE
      WHEN transactions >= 1 AND has_product_revenue THEN 'purchase'
      WHEN transactions IS NULL AND NOT has_product_revenue THEN 'non_purchase'
      ELSE NULL
    END AS session_type
  FROM sessions
),

visitor_level AS (
  -- aggregate to visitor level within month & session_type
  SELECT
    month,
    session_type,
    fullVisitorId,
    SUM(pageviews) AS visitor_pageviews
  FROM classified_sessions
  WHERE session_type IS NOT NULL          -- keep only the two target classes
  GROUP BY month, session_type, fullVisitorId
)

SELECT
  FORMAT_DATE('%Y-%m', PARSE_DATE('%Y%m', month))       AS month,
  session_type,
  ROUND(AVG(visitor_pageviews), 4)                      AS avg_pageviews_per_visitor
FROM visitor_level
GROUP BY month, session_type
ORDER BY month, session_type;