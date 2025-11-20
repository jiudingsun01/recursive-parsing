-- Average number of page-views per user in Dec-2020
-- for purchasers vs. non-purchasers and the difference
WITH dec_events AS (
  SELECT
    user_pseudo_id,
    event_name
  FROM
    `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_202012*`
  WHERE
    _TABLE_SUFFIX BETWEEN '20201201' AND '20201231'
),
user_pageviews AS (
  SELECT
    user_pseudo_id,
    SUM(CASE WHEN event_name = 'page_view' THEN 1 ELSE 0 END)           AS pageviews,
    MAX(CASE WHEN event_name = 'purchase'  THEN 1 ELSE 0 END)           AS is_purchaser
  FROM dec_events
  GROUP BY user_pseudo_id
)
SELECT
  ROUND(AVG(CASE WHEN is_purchaser = 1 THEN pageviews END), 4) AS avg_pageviews_purchasers,
  ROUND(AVG(CASE WHEN is_purchaser = 0 THEN pageviews END), 4) AS avg_pageviews_non_purchasers,
  ROUND(
    AVG(CASE WHEN is_purchaser = 1 THEN pageviews END)
    - AVG(CASE WHEN is_purchaser = 0 THEN pageviews END), 4
  )                                                           AS difference_in_pageviews
FROM user_pageviews;