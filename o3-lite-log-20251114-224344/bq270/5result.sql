/*  Monthly add-to-cart & purchase conversion rates
    (as % of product–detail pageviews) for Jan-Mar 2017          */

WITH product_hits AS (
  SELECT
    -- derive calendar month in YYYY-MM format from the table suffix (the session date)
    FORMAT_DATE('%Y-%m', PARSE_DATE('%Y%m%d', _TABLE_SUFFIX))  AS month,
    
    -- flags for the three kinds of product-level events
    IF(h.eCommerceAction.action_type = '2'
       AND (p.isImpression IS NULL OR p.isImpression = FALSE), 1, 0) AS detail_view,
       
    IF(h.eCommerceAction.action_type = '3'
       AND (p.isImpression IS NULL OR p.isImpression = FALSE), 1, 0) AS add_to_cart,
       
    IF(h.eCommerceAction.action_type = '6'
       AND (p.isImpression IS NULL OR p.isImpression = FALSE), 1, 0) AS purchase
  FROM `bigquery-public-data.google_analytics_sample.ga_sessions_*`  AS s
  CROSS JOIN UNNEST(s.hits)      AS h
  CROSS JOIN UNNEST(h.product)   AS p
  WHERE _TABLE_SUFFIX BETWEEN '20170101' AND '20170331'   -- Jan‒Mar 2017
)

SELECT
  month,
  SUM(detail_view)  AS product_detail_pageviews,
  SUM(add_to_cart)  AS add_to_cart_events,
  SUM(purchase)     AS purchase_events,
  
  ROUND(100 * SAFE_DIVIDE(SUM(add_to_cart), SUM(detail_view)), 4)  AS add_to_cart_rate_pct,
  ROUND(100 * SAFE_DIVIDE(SUM(purchase) , SUM(detail_view)), 4)    AS purchase_conversion_rate_pct
FROM product_hits
GROUP BY month
ORDER BY month;