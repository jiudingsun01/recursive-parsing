-- Average pageviews-per-visitor for purchase vs. non-purchase sessions
-- between 1-Apr-2017 and 31-Jul-2017 (inclusive)

WITH sessions AS (
  SELECT
    fullVisitorId,
    PARSE_DATE('%Y%m%d', date)                    AS session_date,
    IFNULL(totals.pageviews,0)                    AS pageviews,
    totals.transactions                           AS transactions,
    -- did this session record any (non-NULL) product revenue?
    (
      SELECT COUNT(1) > 0
      FROM UNNEST(hits) AS h
      CROSS JOIN UNNEST(h.product) AS p
      WHERE p.productRevenue IS NOT NULL
    ) AS has_product_revenue
  FROM `bigquery-public-data.google_analytics_sample.ga_sessions_*`
  WHERE _TABLE_SUFFIX BETWEEN '20170401' AND '20170731'          -- 1-Apr-2017 … 31-Jul-2017
),

/* keep only sessions that cleanly fall into purchase / non-purchase buckets
   and label them */
classified_sessions AS (
  SELECT
    fullVisitorId,
    FORMAT_DATE('%Y-%m', session_date)            AS month,      -- e.g. 2017-04
    pageviews,
    CASE
      WHEN transactions >= 1
           AND has_product_revenue               THEN 'Purchase'
      WHEN transactions IS NULL
           AND NOT has_product_revenue           THEN 'Non-Purchase'
      ELSE NULL
    END                                            AS session_type
  FROM sessions
  WHERE (transactions >= 1  AND has_product_revenue)
     OR (transactions IS NULL AND NOT has_product_revenue)
),

/* aggregate pageviews to visitor-month level */
visitor_month AS (
  SELECT
    month,
    session_type,
    fullVisitorId,
    SUM(pageviews) AS pageviews_per_visitor
  FROM classified_sessions
  GROUP BY month, session_type, fullVisitorId
)

/* final averages */
SELECT
  month,
  session_type,
  AVG(pageviews_per_visitor) AS avg_pageviews_per_visitor
FROM visitor_month
GROUP BY month, session_type
ORDER BY month, session_type;