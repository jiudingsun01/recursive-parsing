-- Average pageviews per visitor for Purchase vs. Non-purchase sessions
-- (Purchase = totals.transactions ≥ 1  AND at least one productRevenue not NULL)
-- (Non-purchase = totals.transactions IS NULL AND all productRevenue NULL)
-- Period analysed : 2017-04-01 – 2017-07-31

WITH sessions AS (
  SELECT
    -- month in YYYY-MM format
    FORMAT_DATE('%Y-%m',
                PARSE_DATE('%Y%m%d', CONCAT('2017', _TABLE_SUFFIX)))     AS month,
    fullVisitorId                                                   AS visitor_id,

    COALESCE(totals.pageviews,0)                                     AS pageviews,
    SAFE_CAST(totals.transactions AS INT64)                          AS transactions,

    -- Sum of productRevenue (micros) for the whole session
    ( SELECT SUM(p.productRevenue)
      FROM UNNEST(hits) AS h,
           UNNEST(h.product) AS p
      WHERE p.productRevenue IS NOT NULL )                           AS product_revenue
  FROM `bigquery-public-data.google_analytics_sample.ga_sessions_2017*`
  WHERE _TABLE_SUFFIX BETWEEN '0401' AND '0731'          -- 2017-04-01 … 2017-07-31
),

classified AS (
  SELECT
    month,
    visitor_id,
    pageviews,
    CASE
      WHEN transactions >= 1 AND product_revenue IS NOT NULL THEN 'purchase'
      WHEN transactions IS NULL AND product_revenue IS NULL   THEN 'non_purchase'
    END AS session_type
  FROM sessions
  WHERE (transactions >= 1 AND product_revenue IS NOT NULL)
        OR (transactions IS NULL AND product_revenue IS NULL)
),

per_visitor AS (
  -- Aggregate pageviews per visitor per month & session_type
  SELECT
    month,
    session_type,
    visitor_id,
    SUM(pageviews) AS visitor_pageviews
  FROM classified
  GROUP BY month, session_type, visitor_id
)

SELECT
  month,
  session_type,
  ROUND(AVG(visitor_pageviews),4) AS avg_pageviews_per_visitor
FROM per_visitor
GROUP BY month, session_type
ORDER BY month, session_type;