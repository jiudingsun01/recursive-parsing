/*  Monthly add-to-cart & purchase conversion rates
    ( percentage of product-detail page-views ) – Jan-Mar 2017              */

WITH hits_labeled AS (
  SELECT
    -- month in YYYY-MM format (e.g., 2017-01)
    FORMAT_DATE('%Y-%m',
      DATE_TRUNC(PARSE_DATE('%Y%m%d', _TABLE_SUFFIX), MONTH)
    ) AS month,

    -- 1 per hit that is a product-detail view (action_type = '2') and not a list impression
    IF(
      h.eCommerceAction.action_type = '2'
      AND EXISTS (
            SELECT 1
            FROM UNNEST(h.product) AS p
            WHERE p.isImpression IS NULL OR p.isImpression = FALSE
          ),
      1, 0
    ) AS is_detail_view,

    -- 1 per hit that is add-to-cart (action_type = '3')
    IF(h.eCommerceAction.action_type = '3', 1, 0) AS is_add_to_cart,

    -- 1 per hit that is completed purchase (action_type = '6')
    IF(h.eCommerceAction.action_type = '6', 1, 0) AS is_purchase
  FROM `bigquery-public-data.google_analytics_sample.ga_sessions_*`
  CROSS JOIN UNNEST(hits) AS h
  WHERE _TABLE_SUFFIX BETWEEN '20170101' AND '20170331'   -- Jan–Mar 2017
)

SELECT
  month,
  ROUND( SAFE_DIVIDE(SUM(is_add_to_cart), SUM(is_detail_view)) * 100 , 4 )
      AS add_to_cart_conversion_rate_pct,
  ROUND( SAFE_DIVIDE(SUM(is_purchase)   , SUM(is_detail_view)) * 100 , 4 )
      AS purchase_conversion_rate_pct
FROM hits_labeled
GROUP BY month
ORDER BY month;