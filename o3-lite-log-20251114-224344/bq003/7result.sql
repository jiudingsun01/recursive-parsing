/*  Average pageviews-per-visitor for purchase vs. non-purchase sessions
    between 1-Apr-2017 and 31-Jul-2017  (Google Analytics sample data)      */

WITH session_level AS (
  -- 1.  Read the daily session tables for the required period and
  --     decide for every *session* whether it is a purchase or not.
  SELECT
    fullVisitorId,
    SUBSTR(date,1,6)                    AS month,                 -- e.g. 201704
    COALESCE(totals.pageviews,0)        AS pageviews_in_session,
    totals.transactions                 AS transactions,
    
    /* Did this session generate (any) product revenue? */
    EXISTS (
      SELECT 1
      FROM UNNEST(hits) AS h
      CROSS JOIN UNNEST(h.product) AS p
      WHERE p.productRevenue IS NOT NULL
    )                                   AS has_product_revenue
  FROM `bigquery-public-data.google_analytics_sample.ga_sessions_*`
  WHERE _TABLE_SUFFIX BETWEEN '20170401' AND '20170731'
),

classified_sessions AS (
  -- 2. Keep only clearly defined purchase / non-purchase sessions
  SELECT
    fullVisitorId,
    month,
    pageviews_in_session,
    CASE
      WHEN transactions >= 1
           AND has_product_revenue            THEN 'purchase'
      WHEN transactions IS NULL
           AND NOT has_product_revenue        THEN 'non_purchase'
    END                                       AS session_type
  FROM session_level
  WHERE (transactions >= 1  AND has_product_revenue)
        OR (transactions IS NULL AND NOT has_product_revenue)
),

visitor_month AS (
  -- 3. Aggregate to visitor-month level (sum pageviews across that visitor’s
  --    sessions that fall into the same month & type)
  SELECT
    month,
    session_type,
    fullVisitorId,
    SUM(pageviews_in_session) AS visitor_pageviews
  FROM classified_sessions
  GROUP BY month, session_type, fullVisitorId
)

-- 4. Compute average pageviews per visitor for each month & group
SELECT
  month,
  session_type,
  ROUND(AVG(visitor_pageviews), 4) AS avg_pageviews_per_visitor,
  COUNT(DISTINCT fullVisitorId)    AS visitor_count
FROM visitor_month
GROUP BY month, session_type
ORDER BY month, session_type;