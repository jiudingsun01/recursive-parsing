-- Monthly “Add-to-Cart” and “Purchase” conversion rates
-- (as % of Product-Detail page-views) for Jan-Mar 2017
WITH product_events AS (
  SELECT
    -- convert table suffix (YYYYMMDD) to a DATE then truncate to month
    FORMAT_DATE('%Y-%m', DATE_TRUNC(PARSE_DATE('%Y%m%d', _TABLE_SUFFIX), MONTH)) AS month,
    CAST(hit.eCommerceAction.action_type AS INT64)               AS action_type
  FROM `bigquery-public-data.google_analytics_sample.ga_sessions_*`
  -- explode the nested arrays
  CROSS JOIN UNNEST(hits)   AS hit
  CROSS JOIN UNNEST(hit.product) AS product
  -- keep only Jan-Mar 2017 tables
  WHERE _TABLE_SUFFIX BETWEEN '20170101' AND '20170331'
    -- exclude product-list impressions
    AND (product.isImpression IS NULL OR product.isImpression = FALSE)
    -- keep hits that have an eCommerce action type
    AND hit.eCommerceAction.action_type IS NOT NULL
)

SELECT
  month,
  -- Conversion rates as percentage of product-detail views
  ROUND(100 * SAFE_DIVIDE(SUM(CASE WHEN action_type = 3 THEN 1 ELSE 0 END),
                           SUM(CASE WHEN action_type = 2 THEN 1 ELSE 0 END)
                          ),4) AS add_to_cart_conversion_rate,
  ROUND(100 * SAFE_DIVIDE(SUM(CASE WHEN action_type = 6 THEN 1 ELSE 0 END),
                           SUM(CASE WHEN action_type = 2 THEN 1 ELSE 0 END)
                          ),4) AS purchase_conversion_rate
FROM product_events
GROUP BY month
ORDER BY month;