-- Other product (besides “Google Navy Speckled Tee”) bought in the
-- greatest total quantity within the same purchase events in December 2020

WITH tee_purchase_rows AS (           -- purchase rows that contain the tee
  SELECT
    items
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_202012*`
  WHERE event_name = 'purchase'
    AND EXISTS (                      -- keep only if tee is present
          SELECT 1
          FROM UNNEST(items) AS it
          WHERE LOWER(it.item_name) = 'google navy speckled tee'
    )
)

SELECT
  it.item_name        AS other_product,
  SUM(it.quantity)    AS total_quantity
FROM tee_purchase_rows,
     UNNEST(items) AS it
WHERE LOWER(it.item_name) <> 'google navy speckled tee'   -- exclude the tee itself
GROUP BY other_product
ORDER BY total_quantity DESC
LIMIT 1;