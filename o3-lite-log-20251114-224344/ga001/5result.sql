/* Product most frequently bought (highest total quantity) together
   with “Google Navy Speckled Tee” in purchase events during Dec-2020 */

SELECT
  other.item_name      AS product_name,
  SUM(other.quantity)  AS total_quantity
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_202012*` AS e
CROSS JOIN UNNEST(e.items) AS other
WHERE e.event_name = 'purchase'
  -- keep only those purchase events that include the Google Navy Speckled Tee
  AND EXISTS (
        SELECT 1
        FROM UNNEST(e.items) AS tee
        WHERE tee.item_name = 'Google Navy Speckled Tee'
      )
  -- exclude the tee itself from the co-purchase list
  AND other.item_name <> 'Google Navy Speckled Tee'
GROUP BY product_name
ORDER BY total_quantity DESC
LIMIT 1;