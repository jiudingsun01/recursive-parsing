WITH sessions_with_youtube AS (
  SELECT
    fullVisitorId
  FROM (
    SELECT
      fullVisitorId,
      ARRAY(
        SELECT AS STRUCT p.v2ProductName
        FROM UNNEST(hits) AS h
        JOIN UNNEST(h.product) AS p
        WHERE LOWER(p.v2ProductName) LIKE '%youtube%'
          AND IFNULL(p.productQuantity, 0) > 0
      ) AS youtube_products
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170701`
    UNION ALL
    SELECT
      fullVisitorId,
      ARRAY(
        SELECT AS STRUCT p.v2ProductName
        FROM UNNEST(hits) AS h
        JOIN UNNEST(h.product) AS p
        WHERE LOWER(p.v2ProductName) LIKE '%youtube%'
          AND IFNULL(p.productQuantity, 0) > 0
      ) AS youtube_products
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170702`
    UNION ALL
    SELECT
      fullVisitorId,
      ARRAY(
        SELECT AS STRUCT p.v2ProductName
        FROM UNNEST(hits) AS h
        JOIN UNNEST(h.product) AS p
        WHERE LOWER(p.v2ProductName) LIKE '%youtube%'
          AND IFNULL(p.productQuantity, 0) > 0
      ) AS youtube_products
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170703`
    UNION ALL
    SELECT
      fullVisitorId,
      ARRAY(
        SELECT AS STRUCT p.v2ProductName
        FROM UNNEST(hits) AS h
        JOIN UNNEST(h.product) AS p
        WHERE LOWER(p.v2ProductName) LIKE '%youtube%'
          AND IFNULL(p.productQuantity, 0) > 0
      ) AS youtube_products
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170704`
    UNION ALL
    SELECT
      fullVisitorId,
      ARRAY(
        SELECT AS STRUCT p.v2ProductName
        FROM UNNEST(hits) AS h
        JOIN UNNEST(h.product) AS p
        WHERE LOWER(p.v2ProductName) LIKE '%youtube%'
          AND IFNULL(p.productQuantity, 0) > 0
      ) AS youtube_products
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170705`
    UNION ALL
    SELECT
      fullVisitorId,
      ARRAY(
        SELECT AS STRUCT p.v2ProductName
        FROM UNNEST(hits) AS h
        JOIN UNNEST(h.product) AS p
        WHERE LOWER(p.v2ProductName) LIKE '%youtube%'
          AND IFNULL(p.productQuantity, 0) > 0
      ) AS youtube_products
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170706`
    UNION ALL
    SELECT
      fullVisitorId,
      ARRAY(
        SELECT AS STRUCT p.v2ProductName
        FROM UNNEST(hits) AS h
        JOIN UNNEST(h.product) AS p
        WHERE LOWER(p.v2ProductName) LIKE '%youtube%'
          AND IFNULL(p.productQuantity, 0) > 0
      ) AS youtube_products
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170707`
    UNION ALL
    SELECT
      fullVisitorId,
      ARRAY(
        SELECT AS STRUCT p.v2ProductName
        FROM UNNEST(hits) AS h
        JOIN UNNEST(h.product) AS p
        WHERE LOWER(p.v2ProductName) LIKE '%youtube%'
          AND IFNULL(p.productQuantity, 0) > 0
      ) AS youtube_products
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170708`
    UNION ALL
    SELECT
      fullVisitorId,
      ARRAY(
        SELECT AS STRUCT p.v2ProductName
        FROM UNNEST(hits) AS h
        JOIN UNNEST(h.product) AS p
        WHERE LOWER(p.v2ProductName) LIKE '%youtube%'
          AND IFNULL(p.productQuantity, 0) > 0
      ) AS youtube_products
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170709`
    UNION ALL
    SELECT
      fullVisitorId,
      ARRAY(
        SELECT AS STRUCT p.v2ProductName
        FROM UNNEST(hits) AS h
        JOIN UNNEST(h.product) AS p
        WHERE LOWER(p.v2ProductName) LIKE '%youtube%'
          AND IFNULL(p.productQuantity, 0) > 0
      ) AS youtube_products
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170710`
    UNION ALL
    SELECT
      fullVisitorId,
      ARRAY(
        SELECT AS STRUCT p.v2ProductName
        FROM UNNEST(hits) AS h
        JOIN UNNEST(h.product) AS p
        WHERE LOWER(p.v2ProductName) LIKE '%youtube%'
          AND IFNULL(p.productQuantity, 0) > 0
      ) AS youtube_products
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170711`
    UNION ALL
    SELECT
      fullVisitorId,
      ARRAY(
        SELECT AS STRUCT p.v2ProductName
        FROM UNNEST(hits) AS h
        JOIN UNNEST(h.product) AS p
        WHERE LOWER(p.v2ProductName) LIKE '%youtube%'
          AND IFNULL(p.productQuantity, 0) > 0
      ) AS youtube_products
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170712`
    UNION ALL
    SELECT
      fullVisitorId,
      ARRAY(
        SELECT AS STRUCT p.v2ProductName
        FROM UNNEST(hits) AS h
        JOIN UNNEST(h.product) AS p
        WHERE LOWER(p.v2ProductName) LIKE '%youtube%'
          AND IFNULL(p.productQuantity, 0) > 0
      ) AS youtube_products
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170713`
    UNION ALL
    SELECT
      fullVisitorId,
      ARRAY(
        SELECT AS STRUCT p.v2ProductName
        FROM UNNEST(hits) AS h
        JOIN UNNEST(h.product) AS p
        WHERE LOWER(p.v2ProductName) LIKE '%youtube%'
          AND IFNULL(p.productQuantity, 0) > 0
      ) AS youtube_products
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170714`
    UNION ALL
    SELECT
      fullVisitorId,
      ARRAY(
        SELECT AS STRUCT p.v2ProductName
        FROM UNNEST(hits) AS h
        JOIN UNNEST(h.product) AS p
        WHERE LOWER(p.v2ProductName) LIKE '%youtube%'
          AND IFNULL(p.productQuantity, 0) > 0
      ) AS youtube_products
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170715`
    UNION ALL
    SELECT
      fullVisitorId,
      ARRAY(
        SELECT AS STRUCT p.v2ProductName
        FROM UNNEST(hits) AS h
        JOIN UNNEST(h.product) AS p
        WHERE LOWER(p.v2ProductName) LIKE '%youtube%'
          AND IFNULL(p.productQuantity, 0) > 0
      ) AS youtube_products
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170716`
    UNION ALL
    SELECT
      fullVisitorId,
      ARRAY(
        SELECT AS STRUCT p.v2ProductName
        FROM UNNEST(hits) AS h
        JOIN UNNEST(h.product) AS p
        WHERE LOWER(p.v2ProductName) LIKE '%youtube%'
          AND IFNULL(p.productQuantity, 0) > 0
      ) AS youtube_products
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170717`
    UNION ALL
    SELECT
      fullVisitorId,
      ARRAY(
        SELECT AS STRUCT p.v2ProductName
        FROM UNNEST(hits) AS h
        JOIN UNNEST(h.product) AS p
        WHERE LOWER(p.v2ProductName) LIKE '%youtube%'
          AND IFNULL(p.productQuantity, 0) > 0
      ) AS youtube_products
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170718`
    UNION ALL
    SELECT
      fullVisitorId,
      ARRAY(
        SELECT AS STRUCT p.v2ProductName
        FROM UNNEST(hits) AS h
        JOIN UNNEST(h.product) AS p
        WHERE LOWER(p.v2ProductName) LIKE '%youtube%'
          AND IFNULL(p.productQuantity, 0) > 0
      ) AS youtube_products
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170719`
    UNION ALL
    SELECT
      fullVisitorId,
      ARRAY(
        SELECT AS STRUCT p.v2ProductName
        FROM UNNEST(hits) AS h
        JOIN UNNEST(h.product) AS p
        WHERE LOWER(p.v2ProductName) LIKE '%youtube%'
          AND IFNULL(p.productQuantity, 0) > 0
      ) AS youtube_products
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170720`
    UNION ALL
    SELECT
      fullVisitorId,
      ARRAY(
        SELECT AS STRUCT p.v2ProductName
        FROM UNNEST(hits) AS h
        JOIN UNNEST(h.product) AS p
        WHERE LOWER(p.v2ProductName) LIKE '%youtube%'
          AND IFNULL(p.productQuantity, 0) > 0
      ) AS youtube_products
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170721`
    UNION ALL
    SELECT
      fullVisitorId,
      ARRAY(
        SELECT AS STRUCT p.v2ProductName
        FROM UNNEST(hits) AS h
        JOIN UNNEST(h.product) AS p
        WHERE LOWER(p.v2ProductName) LIKE '%youtube%'
          AND IFNULL(p.productQuantity, 0) > 0
      ) AS youtube_products
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170722`
    UNION ALL
    SELECT
      fullVisitorId,
      ARRAY(
        SELECT AS STRUCT p.v2ProductName
        FROM UNNEST(hits) AS h
        JOIN UNNEST(h.product) AS p
        WHERE LOWER(p.v2ProductName) LIKE '%youtube%'
          AND IFNULL(p.productQuantity, 0) > 0
      ) AS youtube_products
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170723`
    UNION ALL
    SELECT
      fullVisitorId,
      ARRAY(
        SELECT AS STRUCT p.v2ProductName
        FROM UNNEST(hits) AS h
        JOIN UNNEST(h.product) AS p
        WHERE LOWER(p.v2ProductName) LIKE '%youtube%'
          AND IFNULL(p.productQuantity, 0) > 0
      ) AS youtube_products
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170724`
    UNION ALL
    SELECT
      fullVisitorId,
      ARRAY(
        SELECT AS STRUCT p.v2ProductName
        FROM UNNEST(hits) AS h
        JOIN UNNEST(h.product) AS p
        WHERE LOWER(p.v2ProductName) LIKE '%youtube%'
          AND IFNULL(p.productQuantity, 0) > 0
      ) AS youtube_products
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170725`
    UNION ALL
    SELECT
      fullVisitorId,
      ARRAY(
        SELECT AS STRUCT p.v2ProductName
        FROM UNNEST(hits) AS h
        JOIN UNNEST(h.product) AS p
        WHERE LOWER(p.v2ProductName) LIKE '%youtube%'
          AND IFNULL(p.productQuantity, 0) > 0
      ) AS youtube_products
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170726`
    UNION ALL
    SELECT
      fullVisitorId,
      ARRAY(
        SELECT AS STRUCT p.v2ProductName
        FROM UNNEST(hits) AS h
        JOIN UNNEST(h.product) AS p
        WHERE LOWER(p.v2ProductName) LIKE '%youtube%'
          AND IFNULL(p.productQuantity, 0) > 0
      ) AS youtube_products
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170727`
    UNION ALL
    SELECT
      fullVisitorId,
      ARRAY(
        SELECT AS STRUCT p.v2ProductName
        FROM UNNEST(hits) AS h
        JOIN UNNEST(h.product) AS p
        WHERE LOWER(p.v2ProductName) LIKE '%youtube%'
          AND IFNULL(p.productQuantity, 0) > 0
      ) AS youtube_products
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170728`
    UNION ALL
    SELECT
      fullVisitorId,
      ARRAY(
        SELECT AS STRUCT p.v2ProductName
        FROM UNNEST(hits) AS h
        JOIN UNNEST(h.product) AS p
        WHERE LOWER(p.v2ProductName) LIKE '%youtube%'
          AND IFNULL(p.productQuantity, 0) > 0
      ) AS youtube_products
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170729`
    UNION ALL
    SELECT
      fullVisitorId,
      ARRAY(
        SELECT AS STRUCT p.v2ProductName
        FROM UNNEST(hits) AS h
        JOIN UNNEST(h.product) AS p
        WHERE LOWER(p.v2ProductName) LIKE '%youtube%'
          AND IFNULL(p.productQuantity, 0) > 0
      ) AS youtube_products
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170730`
    UNION ALL
    SELECT
      fullVisitorId,
      ARRAY(
        SELECT AS STRUCT p.v2ProductName
        FROM UNNEST(hits) AS h
        JOIN UNNEST(h.product) AS p
        WHERE LOWER(p.v2ProductName) LIKE '%youtube%'
          AND IFNULL(p.productQuantity, 0) > 0
      ) AS youtube_products
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170731`
  )
  WHERE ARRAY_LENGTH(youtube_products) > 0
  GROUP BY fullVisitorId
)
SELECT
  s.fullVisitorId,
  s.visitId,
  s.visitStartTime,
  s.date,
  p.v2ProductName,
  p.productQuantity
FROM (
  SELECT * FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170701`
  UNION ALL SELECT * FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170702`
  UNION ALL SELECT * FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170703`
  UNION ALL SELECT * FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170704`
  UNION ALL SELECT * FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170705`
  UNION ALL SELECT * FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170706`
  UNION ALL SELECT * FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170707`
  UNION ALL SELECT * FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170708`
  UNION ALL SELECT * FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170709`
  UNION ALL SELECT * FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170710`
  UNION ALL SELECT * FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170711`
  UNION ALL SELECT * FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170712`
  UNION ALL SELECT * FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170713`
  UNION ALL SELECT * FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170714`
  UNION ALL SELECT * FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170715`
  UNION ALL SELECT * FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170716`
  UNION ALL SELECT * FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170717`
  UNION ALL SELECT * FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170718`
  UNION ALL SELECT * FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170719`
  UNION ALL SELECT * FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170720`
  UNION ALL SELECT * FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170721`
  UNION ALL SELECT * FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170722`
  UNION ALL SELECT * FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170723`
  UNION ALL SELECT * FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170724`
  UNION ALL SELECT * FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170725`
  UNION ALL SELECT * FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170726`
  UNION ALL SELECT * FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170727`
  UNION ALL SELECT * FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170728`
  UNION ALL SELECT * FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170729`
  UNION ALL SELECT * FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170730`
  UNION ALL SELECT * FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170731`
) s
JOIN sessions_with_youtube sy ON s.fullVisitorId = sy.fullVisitorId
LEFT JOIN UNNEST(s.hits) h
LEFT JOIN UNNEST(h.product) p
WHERE p.v2ProductName IS NOT NULL
  AND IFNULL(p.productQuantity, 0) > 0