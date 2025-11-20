WITH dec_events AS (
  -- Keep only December-2020 rows that are either page_view or purchase
  SELECT
    user_pseudo_id,
    event_name
  FROM
    `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_202012*`
  WHERE
    _TABLE_SUFFIX BETWEEN '20201201' AND '20201231'       -- only December 2020 tables
    AND event_name IN ('page_view', 'purchase')           -- only needed events
),

user_pageviews AS (
  -- Derive page-view count and purchaser flag per user
  SELECT
    user_pseudo_id,
    SUM(CASE WHEN event_name = 'page_view' THEN 1 ELSE 0 END) AS pageviews,
    IF(MAX(CASE WHEN event_name = 'purchase' THEN 1 ELSE 0 END) = 1, 1, 0) AS is_purchaser
  FROM
    dec_events
  GROUP BY
    user_pseudo_id
),

averages AS (
  -- Average page-views for purchasers vs. non-purchasers
  SELECT
    AVG(CASE WHEN is_purchaser = 1 THEN pageviews END) AS avg_pageviews_purchasers,
    AVG(CASE WHEN is_purchaser = 0 THEN pageviews END) AS avg_pageviews_non_purchasers
  FROM
    user_pageviews
)

SELECT
  ROUND(avg_pageviews_purchasers, 4)     AS avg_pageviews_purchasers,
  ROUND(avg_pageviews_non_purchasers, 4) AS avg_pageviews_non_purchasers,
  ROUND(avg_pageviews_purchasers - avg_pageviews_non_purchasers, 4) AS avg_difference
FROM
  averages;