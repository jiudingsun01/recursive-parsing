/* Product (other than the Google Navy Speckled Tee) purchased in the
   highest total quantity together with that tee during December-2020 */

SELECT
  other.item_name AS most_purchased_alongside_tee,
  SUM(other.quantity) AS total_quantity
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_202012*` AS evt
JOIN UNNEST(evt.items) AS other
WHERE evt.event_name = 'purchase'                    -- only purchase events
  -- keep only purchase rows that include the Google Navy Speckled Tee
  AND EXISTS (
        SELECT 1
        FROM UNNEST(evt.items) AS tee
        WHERE tee.item_name = 'Google Navy Speckled Tee'
      )
  AND other.item_name <> 'Google Navy Speckled Tee'  -- exclude the tee itself
GROUP BY other.item_name
ORDER BY total_quantity DESC
LIMIT 1;