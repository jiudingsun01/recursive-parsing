/*  Monthly add-to-cart and purchase conversion rates
    (as % of product-detail pageviews) – Jan – Mar 2017                  */

WITH actions AS (
  SELECT
    PARSE_DATE('%Y%m%d', `date`)                         AS event_date,
    h.eCommerceAction.action_type                        AS action_type
  FROM `bigquery-public-data.google_analytics_sample.ga_sessions_*` AS s
  CROSS JOIN UNNEST(s.hits) AS h
  WHERE _TABLE_SUFFIX BETWEEN '20170101' AND '20170331'
        -- keep only the three relevant action types
        AND h.eCommerceAction.action_type IN ('2','3','6')
)

SELECT
  FORMAT_DATE('%Y-%m', event_date)                                                             AS month,
  ROUND(
        100 * SAFE_DIVIDE(
              SUM(CASE WHEN action_type = '3' THEN 1 ELSE 0 END),      -- add-to-cart hits
              SUM(CASE WHEN action_type = '2' THEN 1 ELSE 0 END)       -- product-detail hits
        ), 4)                                                                                                AS add_to_cart_conversion_rate_pct,
  ROUND(
        100 * SAFE_DIVIDE(
              SUM(CASE WHEN action_type = '6' THEN 1 ELSE 0 END),      -- purchase hits
              SUM(CASE WHEN action_type = '2' THEN 1 ELSE 0 END)       -- product-detail hits
        ), 4)                                                                                                AS purchase_conversion_rate_pct
FROM actions
GROUP BY month
ORDER BY month;