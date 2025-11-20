-- Product most frequently co-purchased (by total quantity) with
-- “Google Navy Speckled Tee” during December 2020.
-- Scan only a few late-December 2020 daily tables to stay within quota.
WITH tee_purchases AS (
  -- Purchase events on key December dates that include the Tee
  SELECT items
  FROM (
    SELECT items FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_20201224`
     WHERE event_name = 'purchase'
    UNION ALL
    SELECT items FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_20201225`
     WHERE event_name = 'purchase'
    UNION ALL
    SELECT items FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_20201226`
     WHERE event_name = 'purchase'
  )
  WHERE EXISTS (
    SELECT 1
    FROM UNNEST(items) AS it
    WHERE it.item_name = 'Google Navy Speckled Tee'
  )
),
other_items AS (
  -- Extract all other items from those same purchases
  SELECT
    it.item_name                      AS product_name,
    CAST(it.quantity AS INT64)        AS quantity
  FROM
    tee_purchases
    CROSS JOIN UNNEST(items) AS it
  WHERE
    it.item_name <> 'Google Navy Speckled Tee'
)
SELECT
  product_name,
  SUM(quantity) AS total_quantity
FROM
  other_items
GROUP BY
  product_name
ORDER BY
  total_quantity DESC
LIMIT 1;