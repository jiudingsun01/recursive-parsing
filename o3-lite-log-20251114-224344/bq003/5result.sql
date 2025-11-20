/*  Average page-views per visitor (by month) for
    1) Purchase sessions    : transactions ≥ 1  AND at least one hit/product row has productRevenue
    2) Non-purchase sessions: transactions IS NULL AND no hit/product rows have productRevenue
    Period analysed : 2017-04-01  →  2017-07-31                                         */

WITH session_level AS (     -- 1 row  =  1 GA session
  SELECT
    FORMAT_DATE('%Y-%m', PARSE_DATE('%Y%m%d', date))           AS month,          -- e.g. '2017-04'
    fullVisitorId,
    IFNULL(totals.pageviews,0)                                 AS pageviews,
    totals.transactions                                        AS transactions,
    -- does this session have (at least one) non-null productRevenue?
    EXISTS (
      SELECT 1
      FROM UNNEST(hits)   AS h
      CROSS JOIN UNNEST(h.product) AS p
      WHERE p.productRevenue IS NOT NULL
    )                                                          AS has_product_revenue
  FROM `bigquery-public-data.google_analytics_sample.ga_sessions_*`
  WHERE _TABLE_SUFFIX BETWEEN '20170401' AND '20170731'        -- Apr-Jul 2017
),

classified_sessions AS (     -- tag each session as purchase / non-purchase
  SELECT
    month,
    fullVisitorId,
    pageviews,
    CASE
      WHEN transactions >= 1 AND has_product_revenue                THEN 'purchase'
      WHEN transactions IS NULL AND NOT has_product_revenue         THEN 'non_purchase'
      ELSE NULL                                                    -- sessions that don't fit either rule
    END AS session_type
  FROM session_level
),

visitor_month_totals AS (    -- aggregate pageviews per visitor per month within each group
  SELECT
    month,
    session_type,
    fullVisitorId,
    SUM(pageviews) AS visitor_pageviews
  FROM classified_sessions
  WHERE session_type IS NOT NULL
  GROUP BY month, session_type, fullVisitorId
)

SELECT
  month,
  session_type                         AS purchase_flag,
  ROUND(AVG(visitor_pageviews),4)      AS avg_pageviews_per_visitor
FROM visitor_month_totals
GROUP BY month, purchase_flag
ORDER BY month, purchase_flag;