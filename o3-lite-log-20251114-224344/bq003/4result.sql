-- Average pageviews per visitor for purchase vs. non-purchase sessions
-- between 1-Apr-2017 and 31-Jul-2017 (inclusive)

WITH sessions AS (
  -- 1.  Pull the required sessions and determine if they contain product revenue
  SELECT
    fullVisitorId,
    FORMAT_DATE('%Y-%m', PARSE_DATE('%Y%m%d', date))                         AS month,
    COALESCE(totals.pageviews, 0)                                            AS pageviews,
    totals.transactions                                                      AS transactions,
    -- flag if this session has at least one product with non-NULL revenue
    EXISTS (
      SELECT 1
      FROM UNNEST(hits)            AS h
      LEFT JOIN UNNEST(h.product)  AS p
      WHERE p.productRevenue IS NOT NULL
    )                                                                        AS has_product_revenue
  FROM `bigquery-public-data.google_analytics_sample.ga_sessions_*`
  WHERE _TABLE_SUFFIX BETWEEN '20170401' AND '20170731'   -- 1 Apr – 31 Jul 2017
        AND fullVisitorId IS NOT NULL
), classified AS (
  -- 2.  Classify each session
  SELECT
    fullVisitorId,
    month,
    pageviews,
    CASE
      WHEN transactions >= 1 AND has_product_revenue              THEN 'Purchase'
      WHEN transactions IS NULL AND NOT has_product_revenue       THEN 'Non-Purchase'
      ELSE 'Other'
    END                                                           AS session_type
  FROM sessions
), filtered AS (
  -- 3.  Keep only sessions clearly classifiable as Purchase / Non-Purchase
  SELECT *
  FROM   classified
  WHERE  session_type IN ('Purchase', 'Non-Purchase')
), per_visitor_month AS (
  -- 4.  Aggregate pageviews per visitor per month within each session type
  SELECT
    month,
    session_type,
    fullVisitorId,
    SUM(pageviews) AS visitor_pageviews
  FROM   filtered
  GROUP  BY month, session_type, fullVisitorId
)
-- 5.  Compute average pageviews per visitor for each month & group
SELECT
  month,
  session_type,
  ROUND(AVG(visitor_pageviews), 4) AS avg_pageviews_per_visitor
FROM   per_visitor_month
GROUP  BY month, session_type
ORDER  BY month, session_type;