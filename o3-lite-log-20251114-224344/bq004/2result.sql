-- Find, in July-2017, the non-“YouTube” product with the largest total quantity
WITH july_products AS (
  SELECT
    fullVisitorId,
    product.v2ProductName                         AS product_name,
    LOWER(product.v2ProductName)                  AS product_name_lc,
    COALESCE(product.productQuantity, 1)          AS qty
  FROM `bigquery-public-data.google_analytics_sample.ga_sessions_201707*`,
       UNNEST(hits)   AS hit
  CROSS JOIN UNNEST(hit.product) AS product
  WHERE hit.eCommerceAction.action_type = '6'           -- completed purchase
        AND product.v2ProductName IS NOT NULL
),

youtube_buyers AS (         -- visitors who bought any YouTube-related product
  SELECT DISTINCT fullVisitorId
  FROM july_products
  WHERE product_name_lc LIKE '%youtube%'
),

non_youtube_purchases AS (
  SELECT
    jp.product_name,
    SUM(jp.qty) AS total_quantity
  FROM july_products AS jp
  JOIN youtube_buyers AS y
    ON jp.fullVisitorId = y.fullVisitorId
  WHERE jp.product_name_lc NOT LIKE '%youtube%'          -- exclude YouTube products
  GROUP BY jp.product_name
)

SELECT
  product_name,
  total_quantity
FROM non_youtube_purchases
ORDER BY total_quantity DESC
LIMIT 1;