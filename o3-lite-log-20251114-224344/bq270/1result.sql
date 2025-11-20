-- Monthly add-to-cart and purchase conversion rates
-- (as % of product-detail pageviews) for Jan-Mar 2017

WITH hit_actions AS (
  SELECT
    FORMAT_DATE('%Y-%m', PARSE_DATE('%Y%m%d', date)) AS month,
    h.eCommerceAction.action_type                   AS action_type
  FROM
    `bigquery-public-data.google_analytics_sample.ga_sessions_*`,
    UNNEST(hits) AS h
  WHERE
    _TABLE_SUFFIX BETWEEN '20170101' AND '20170331'
    AND h.eCommerceAction.action_type IN ('2','3','6')   -- 2=detail, 3=add-to-cart, 6=purchase
)

SELECT
  month,
  COUNTIF(action_type = '3')                                           AS add_to_cart_hits,
  COUNTIF(action_type = '6')                                           AS purchase_hits,
  COUNTIF(action_type = '2')                                           AS product_detail_views,
  ROUND(SAFE_DIVIDE(COUNTIF(action_type = '3'),
                    COUNTIF(action_type = '2')) * 100, 4)              AS add_to_cart_conversion_rate_pct,
  ROUND(SAFE_DIVIDE(COUNTIF(action_type = '6'),
                    COUNTIF(action_type = '2')) * 100, 4)              AS purchase_conversion_rate_pct
FROM
  hit_actions
GROUP BY
  month
ORDER BY
  month;