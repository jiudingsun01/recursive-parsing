-- Monthly “add-to-cart” and “purchase” conversion rates
-- (as % of product–detail page-views) for Jan-Mar 2017
WITH product_events AS (
  SELECT
    DATE_TRUNC(PARSE_DATE('%Y%m%d', _TABLE_SUFFIX), MONTH)        AS month,
    h.eCommerceAction.action_type                                 AS action_type
  FROM `bigquery-public-data.google_analytics_sample.ga_sessions_*`,
       UNNEST(hits)   AS h
  -- keep only rows that have at least one product which is NOT an impression
  JOIN UNNEST(h.product) AS p
  ON  TRUE
  WHERE _TABLE_SUFFIX BETWEEN '20170101' AND '20170331'
    AND (p.isImpression IS NULL OR p.isImpression = FALSE)
)
SELECT
  FORMAT_DATE('%Y-%m', month)                                                      AS month,
  ROUND(
        SAFE_DIVIDE(
          SUM(CASE WHEN action_type = '3' THEN 1 ELSE 0 END),      -- add-to-cart
          SUM(CASE WHEN action_type = '2' THEN 1 ELSE 0 END)       -- product-detail views
        ) * 100
        , 4)                                                       AS add_to_cart_conversion_rate_pct,
  ROUND(
        SAFE_DIVIDE(
          SUM(CASE WHEN action_type = '6' THEN 1 ELSE 0 END),      -- purchases
          SUM(CASE WHEN action_type = '2' THEN 1 ELSE 0 END)       -- product-detail views
        ) * 100
        , 4)                                                       AS purchase_conversion_rate_pct
FROM product_events
GROUP BY month
ORDER BY month;