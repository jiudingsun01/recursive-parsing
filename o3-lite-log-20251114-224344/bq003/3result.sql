-- Average pageviews per visitor for purchase vs. non-purchase sessions
WITH sessions AS (
  SELECT
    fullVisitorId,
    -- month in YYYY-MM format
    FORMAT_DATE('%Y-%m', PARSE_DATE('%Y%m%d', date)) AS month,
    IFNULL(totals.pageviews,0)                    AS pageviews,
    -- detect if any productRevenue present in the session
    EXISTS (
      SELECT 1
      FROM UNNEST(hits) AS h
      CROSS JOIN UNNEST(h.product) AS p
      WHERE p.productRevenue IS NOT NULL
    )                                             AS has_product_revenue,
    totals.transactions                           AS transactions
  FROM `bigquery-public-data.google_analytics_sample.ga_sessions_*`
  WHERE _TABLE_SUFFIX BETWEEN '20170401' AND '20170731'
),
classified AS (
  SELECT
    month,
    fullVisitorId,
    pageviews,
    CASE
      WHEN transactions >= 1
        AND has_product_revenue                   THEN 'purchase'
      WHEN transactions IS NULL
        AND NOT has_product_revenue               THEN 'non_purchase'
      ELSE NULL
    END                                           AS session_type
  FROM sessions
),
-- keep only sessions that cleanly fall into purchase / non-purchase
eligible AS (
  SELECT
    month,
    session_type,
    fullVisitorId,
    SUM(pageviews) AS pageviews_per_visitor
  FROM classified
  WHERE session_type IS NOT NULL
  GROUP BY
    month,
    session_type,
    fullVisitorId
)
SELECT
  month,
  session_type,
  ROUND(AVG(pageviews_per_visitor), 4) AS avg_pageviews_per_visitor
FROM eligible
GROUP BY
  month,
  session_type
ORDER BY
  month,
  session_type;