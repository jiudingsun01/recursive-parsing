-- Non-“YouTube” product with the highest quantity bought in July-2017
-- among visitors who purchased at least one “YouTube” product
WITH july_products AS (
  -- Explode July-2017 sessions to product-level rows
  SELECT
    s.fullVisitorId,
    p.v2ProductName            AS product_name,
    SAFE_CAST(p.productQuantity AS INT64) AS qty
  FROM `bigquery-public-data.google_analytics_sample.ga_sessions_201707*` AS s,
       UNNEST(s.hits)   AS h,
       UNNEST(h.product) AS p
  WHERE p.productQuantity IS NOT NULL
        AND p.productQuantity > 0
        AND p.v2ProductName IS NOT NULL
),

youtube_buyers AS (
  -- Visitors who bought at least one product whose name contains “youtube”
  SELECT DISTINCT fullVisitorId
  FROM july_products
  WHERE LOWER(product_name) LIKE '%youtube%'
),

non_youtube_purchases AS (
  -- Purchases (and quantities) of products WITHOUT “youtube” in the name
  -- made by those same visitors
  SELECT
    jp.product_name,
    SUM(jp.qty) AS total_qty
  FROM july_products AS jp
  JOIN youtube_buyers AS y
    ON jp.fullVisitorId = y.fullVisitorId
  WHERE LOWER(jp.product_name) NOT LIKE '%youtube%'
  GROUP BY jp.product_name
)

-- Return the product with the highest total quantity
SELECT
  product_name,
  total_qty
FROM non_youtube_purchases
ORDER BY total_qty DESC
LIMIT 1;