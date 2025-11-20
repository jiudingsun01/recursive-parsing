WITH purchases AS (
  -- All purchased products (Completed purchase = action_type 6) in July-2017
  SELECT
    s.fullVisitorId,
    p.v2ProductName                       AS product_name,
    COALESCE(p.productQuantity, 1)        AS quantity          -- fallback to 1
  FROM `bigquery-public-data.google_analytics_sample.ga_sessions_201707*` AS s
  CROSS JOIN UNNEST(s.hits)    AS h
  CROSS JOIN UNNEST(h.product) AS p
  WHERE h.eCommerceAction.action_type = '6'      -- completed purchase
    AND p.v2ProductName IS NOT NULL
),

youtube_buyers AS (
  -- Visitors who bought at least one product whose name contains “YouTube”
  SELECT DISTINCT fullVisitorId
  FROM purchases
  WHERE LOWER(product_name) LIKE '%youtube%'
),

product_totals AS (
  -- Aggregate quantities of NON-YouTube products bought by those visitors
  SELECT
    pr.product_name,
    SUM(pr.quantity) AS total_qty
  FROM purchases AS pr
  JOIN youtube_buyers AS y
    ON pr.fullVisitorId = y.fullVisitorId
  WHERE LOWER(pr.product_name) NOT LIKE '%youtube%'
  GROUP BY pr.product_name
)

-- Return the product with the highest total quantity
SELECT
  product_name,
  total_qty
FROM product_totals
ORDER BY total_qty DESC
LIMIT 1;