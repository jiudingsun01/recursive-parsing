/*  Monthly add-to-cart & purchase conversion rates  
    ( % of product–detail pageviews ), Jan-Mar 2017                      */

WITH product_events AS (
  SELECT
    -- month in YYYY-MM format
    FORMAT_DATE('%Y-%m', PARSE_DATE('%Y%m%d', _TABLE_SUFFIX)) AS month,
    -- eCommerce action that happened on this product
    h.eCommerceAction.action_type          AS action_type
  FROM `bigquery-public-data.google_analytics_sample.ga_sessions_*` AS s
  CROSS JOIN UNNEST(s.hits)    AS h
  CROSS JOIN UNNEST(IFNULL(h.product, [])) AS p          -- one row per product in hit
  WHERE _TABLE_SUFFIX BETWEEN '20170101' AND '20170331'  -- Jan-Mar 2017 tables only
        -- ignore product impressions; keep real interactions
        AND (p.isImpression IS NULL OR p.isImpression = FALSE)
        -- keep only product-detail views(2), add-to-cart(3) and purchases(6)
        AND h.eCommerceAction.action_type IN ('2','3','6')
)

SELECT
  month,
  ROUND(
        SAFE_DIVIDE(
          SUM(CASE WHEN action_type = '3' THEN 1 ELSE 0 END),   -- add-to-cart
          SUM(CASE WHEN action_type = '2' THEN 1 ELSE 0 END)    -- product detail views
        ) * 100
       ,4) AS add_to_cart_conversion_percent,
  ROUND(
        SAFE_DIVIDE(
          SUM(CASE WHEN action_type = '6' THEN 1 ELSE 0 END),   -- purchases
          SUM(CASE WHEN action_type = '2' THEN 1 ELSE 0 END)    -- product detail views
        ) * 100
       ,4) AS purchase_conversion_percent
FROM product_events
GROUP BY month
ORDER BY month;