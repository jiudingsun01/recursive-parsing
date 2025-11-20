/* Monthly add-to-cart and purchase conversion rates
   (% of product-detail pageviews) – Jan-Mar 2017 */

WITH product_level_hits AS (
  SELECT
    SUBSTR(date, 1, 6) AS month,                       -- e.g. 201701
    h.eCommerceAction.action_type AS action_type,      -- GA action type (as STRING)
    p.isImpression AS is_impression
  FROM `bigquery-public-data.google_analytics_sample.ga_sessions_*` AS s
  -- explode to product level
  CROSS JOIN UNNEST(s.hits)    AS h
  CROSS JOIN UNNEST(h.product) AS p
  WHERE _TABLE_SUFFIX BETWEEN '20170101' AND '20170331'   -- limit to Jan–Mar 2017
)

SELECT
  month,
  ROUND(
    100 * SAFE_DIVIDE(
      SUM(CASE WHEN action_type = '3' AND (is_impression IS NULL OR is_impression = FALSE) THEN 1 END),
      SUM(CASE WHEN action_type = '2' AND (is_impression IS NULL OR is_impression = FALSE) THEN 1 END)
    ),
    4
  ) AS add_to_cart_conversion_rate_pct,
  ROUND(
    100 * SAFE_DIVIDE(
      SUM(CASE WHEN action_type = '6' AND (is_impression IS NULL OR is_impression = FALSE) THEN 1 END),
      SUM(CASE WHEN action_type = '2' AND (is_impression IS NULL OR is_impression = FALSE) THEN 1 END)
    ),
    4
  ) AS purchase_conversion_rate_pct
FROM product_level_hits
GROUP BY month
ORDER BY month;