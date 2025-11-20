/* Product (without “YouTube” in its name) with the highest quantity
   bought in July 2017 by visitors who purchased any YouTube-related product */
WITH product_purchases AS (
  -- All completed-purchase product rows in July 2017
  SELECT
    t.fullVisitorId,
    p.v2ProductName             AS product_name,
    COALESCE(p.productQuantity, 1) AS qty
  FROM `bigquery-public-data.google_analytics_sample.ga_sessions_201707*` AS t
  -- explode hits then products
  CROSS JOIN UNNEST(t.hits)    AS h
  CROSS JOIN UNNEST(h.product) AS p
  WHERE h.eCommerceAction.action_type = '6'             -- completed purchase
        AND p.v2ProductName IS NOT NULL
),
youtube_buyers AS (
  -- Visitors who bought any “YouTube” product
  SELECT DISTINCT fullVisitorId
  FROM product_purchases
  WHERE LOWER(product_name) LIKE '%youtube%'
),
non_youtube_sales AS (
  -- Purchases of non-YouTube products by those visitors
  SELECT
    product_name,
    SUM(qty) AS total_qty
  FROM product_purchases
  WHERE fullVisitorId IN (SELECT fullVisitorId FROM youtube_buyers)
    AND LOWER(product_name) NOT LIKE '%youtube%'
  GROUP BY product_name
)
SELECT
  product_name,
  total_qty
FROM non_youtube_sales
ORDER BY total_qty DESC
LIMIT 1;