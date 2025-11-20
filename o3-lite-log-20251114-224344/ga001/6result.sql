/* Product (other than the target tee itself) with the highest total
   quantity bought in the same December-2020 transactions that included
   the Google Navy Speckled Tee                                       */

WITH tee_tx AS (
  -- 1.  Identify all December-2020 transactions that contained the tee
  SELECT DISTINCT
         e.ecommerce.transaction_id AS transaction_id
  FROM   `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_202012*` AS e
  JOIN   UNNEST(e.items) AS it
  WHERE  e.event_name = 'purchase'
         AND e.ecommerce.transaction_id IS NOT NULL
         -- flexible, case-insensitive match on the tee’s name
         AND LOWER(it.item_name) LIKE '%google%navy%speckled%tee%'
),

co_purchases AS (
  -- 2.  For those transactions, collect all other items and sum quantities
  SELECT
    it.item_name              AS product_name,
    SUM(it.quantity) AS total_quantity
  FROM   `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_202012*` AS e
  JOIN   tee_tx t
         ON e.ecommerce.transaction_id = t.transaction_id
  JOIN   UNNEST(e.items) AS it
  WHERE  e.event_name = 'purchase'
         AND it.item_name IS NOT NULL
         -- exclude the tee itself
         AND LOWER(it.item_name) NOT LIKE '%google%navy%speckled%tee%'
  GROUP BY product_name
)

-- 3.  Return the single most-frequently co-purchased product
SELECT
  product_name      AS other_product_purchased,
  total_quantity
FROM co_purchases
ORDER BY total_quantity DESC
LIMIT 1;