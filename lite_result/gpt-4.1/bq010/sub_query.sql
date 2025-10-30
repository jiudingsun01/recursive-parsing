WITH buyers AS (
  SELECT DISTINCT fullVisitorId
  FROM (
    SELECT fullVisitorId,
      ARRAY(
        SELECT AS STRUCT product.v2ProductName
        FROM UNNEST(hits) AS hit
        JOIN UNNEST(hit.product) AS product
        WHERE product.v2ProductName = 'Youtube Men’s Vintage Henley'
          AND hit.eCommerceAction.action_type = '6'
      ) AS purchased
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170701`
    UNION ALL
    SELECT fullVisitorId,
      ARRAY(
        SELECT AS STRUCT product.v2ProductName
        FROM UNNEST(hits) AS hit
        JOIN UNNEST(hit.product) AS product
        WHERE product.v2ProductName = 'Youtube Men’s Vintage Henley'
          AND hit.eCommerceAction.action_type = '6'
      ) AS purchased
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170702`
    UNION ALL
    SELECT fullVisitorId,
      ARRAY(
        SELECT AS STRUCT product.v2ProductName
        FROM UNNEST(hits) AS hit
        JOIN UNNEST(hit.product) AS product
        WHERE product.v2ProductName = 'Youtube Men’s Vintage Henley'
          AND hit.eCommerceAction.action_type = '6'
      ) AS purchased
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170703`
    UNION ALL
    SELECT fullVisitorId,
      ARRAY(
        SELECT AS STRUCT product.v2ProductName
        FROM UNNEST(hits) AS hit
        JOIN UNNEST(hit.product) AS product
        WHERE product.v2ProductName = 'Youtube Men’s Vintage Henley'
          AND hit.eCommerceAction.action_type = '6'
      ) AS purchased
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170704`
    UNION ALL
    SELECT fullVisitorId,
      ARRAY(
        SELECT AS STRUCT product.v2ProductName
        FROM UNNEST(hits) AS hit
        JOIN UNNEST(hit.product) AS product
        WHERE product.v2ProductName = 'Youtube Men’s Vintage Henley'
          AND hit.eCommerceAction.action_type = '6'
      ) AS purchased
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170705`
    UNION ALL
    SELECT fullVisitorId,
      ARRAY(
        SELECT AS STRUCT product.v2ProductName
        FROM UNNEST(hits) AS hit
        JOIN UNNEST(hit.product) AS product
        WHERE product.v2ProductName = 'Youtube Men’s Vintage Henley'
          AND hit.eCommerceAction.action_type = '6'
      ) AS purchased
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170706`
    UNION ALL
    SELECT fullVisitorId,
      ARRAY(
        SELECT AS STRUCT product.v2ProductName
        FROM UNNEST(hits) AS hit
        JOIN UNNEST(hit.product) AS product
        WHERE product.v2ProductName = 'Youtube Men’s Vintage Henley'
          AND hit.eCommerceAction.action_type = '6'
      ) AS purchased
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170707`
    UNION ALL
    SELECT fullVisitorId,
      ARRAY(
        SELECT AS STRUCT product.v2ProductName
        FROM UNNEST(hits) AS hit
        JOIN UNNEST(hit.product) AS product
        WHERE product.v2ProductName = 'Youtube Men’s Vintage Henley'
          AND hit.eCommerceAction.action_type = '6'
      ) AS purchased
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170708`
    UNION ALL
    SELECT fullVisitorId,
      ARRAY(
        SELECT AS STRUCT product.v2ProductName
        FROM UNNEST(hits) AS hit
        JOIN UNNEST(hit.product) AS product
        WHERE product.v2ProductName = 'Youtube Men’s Vintage Henley'
          AND hit.eCommerceAction.action_type = '6'
      ) AS purchased
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170709`
    UNION ALL
    SELECT fullVisitorId,
      ARRAY(
        SELECT AS STRUCT product.v2ProductName
        FROM UNNEST(hits) AS hit
        JOIN UNNEST(hit.product) AS product
        WHERE product.v2ProductName = 'Youtube Men’s Vintage Henley'
          AND hit.eCommerceAction.action_type = '6'
      ) AS purchased
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170710`
    UNION ALL
    SELECT fullVisitorId,
      ARRAY(
        SELECT AS STRUCT product.v2ProductName
        FROM UNNEST(hits) AS hit
        JOIN UNNEST(hit.product) AS product
        WHERE product.v2ProductName = 'Youtube Men’s Vintage Henley'
          AND hit.eCommerceAction.action_type = '6'
      ) AS purchased
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170711`
    UNION ALL
    SELECT fullVisitorId,
      ARRAY(
        SELECT AS STRUCT product.v2ProductName
        FROM UNNEST(hits) AS hit
        JOIN UNNEST(hit.product) AS product
        WHERE product.v2ProductName = 'Youtube Men’s Vintage Henley'
          AND hit.eCommerceAction.action_type = '6'
      ) AS purchased
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170712`
    UNION ALL
    SELECT fullVisitorId,
      ARRAY(
        SELECT AS STRUCT product.v2ProductName
        FROM UNNEST(hits) AS hit
        JOIN UNNEST(hit.product) AS product
        WHERE product.v2ProductName = 'Youtube Men’s Vintage Henley'
          AND hit.eCommerceAction.action_type = '6'
      ) AS purchased
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170713`
    UNION ALL
    SELECT fullVisitorId,
      ARRAY(
        SELECT AS STRUCT product.v2ProductName
        FROM UNNEST(hits) AS hit
        JOIN UNNEST(hit.product) AS product
        WHERE product.v2ProductName = 'Youtube Men’s Vintage Henley'
          AND hit.eCommerceAction.action_type = '6'
      ) AS purchased
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170714`
    UNION ALL
    SELECT fullVisitorId,
      ARRAY(
        SELECT AS STRUCT product.v2ProductName
        FROM UNNEST(hits) AS hit
        JOIN UNNEST(hit.product) AS product
        WHERE product.v2ProductName = 'Youtube Men’s Vintage Henley'
          AND hit.eCommerceAction.action_type = '6'
      ) AS purchased
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170715`
    UNION ALL
    SELECT fullVisitorId,
      ARRAY(
        SELECT AS STRUCT product.v2ProductName
        FROM UNNEST(hits) AS hit
        JOIN UNNEST(hit.product) AS product
        WHERE product.v2ProductName = 'Youtube Men’s Vintage Henley'
          AND hit.eCommerceAction.action_type = '6'
      ) AS purchased
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170716`
    UNION ALL
    SELECT fullVisitorId,
      ARRAY(
        SELECT AS STRUCT product.v2ProductName
        FROM UNNEST(hits) AS hit
        JOIN UNNEST(hit.product) AS product
        WHERE product.v2ProductName = 'Youtube Men’s Vintage Henley'
          AND hit.eCommerceAction.action_type = '6'
      ) AS purchased
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170717`
    UNION ALL
    SELECT fullVisitorId,
      ARRAY(
        SELECT AS STRUCT product.v2ProductName
        FROM UNNEST(hits) AS hit
        JOIN UNNEST(hit.product) AS product
        WHERE product.v2ProductName = 'Youtube Men’s Vintage Henley'
          AND hit.eCommerceAction.action_type = '6'
      ) AS purchased
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170718`
    UNION ALL
    SELECT fullVisitorId,
      ARRAY(
        SELECT AS STRUCT product.v2ProductName
        FROM UNNEST(hits) AS hit
        JOIN UNNEST(hit.product) AS product
        WHERE product.v2ProductName = 'Youtube Men’s Vintage Henley'
          AND hit.eCommerceAction.action_type = '6'
      ) AS purchased
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170719`
    UNION ALL
    SELECT fullVisitorId,
      ARRAY(
        SELECT AS STRUCT product.v2ProductName
        FROM UNNEST(hits) AS hit
        JOIN UNNEST(hit.product) AS product
        WHERE product.v2ProductName = 'Youtube Men’s Vintage Henley'
          AND hit.eCommerceAction.action_type = '6'
      ) AS purchased
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170720`
    UNION ALL
    SELECT fullVisitorId,
      ARRAY(
        SELECT AS STRUCT product.v2ProductName
        FROM UNNEST(hits) AS hit
        JOIN UNNEST(hit.product) AS product
        WHERE product.v2ProductName = 'Youtube Men’s Vintage Henley'
          AND hit.eCommerceAction.action_type = '6'
      ) AS purchased
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170721`
    UNION ALL
    SELECT fullVisitorId,
      ARRAY(
        SELECT AS STRUCT product.v2ProductName
        FROM UNNEST(hits) AS hit
        JOIN UNNEST(hit.product) AS product
        WHERE product.v2ProductName = 'Youtube Men’s Vintage Henley'
          AND hit.eCommerceAction.action_type = '6'
      ) AS purchased
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170722`
    UNION ALL
    SELECT fullVisitorId,
      ARRAY(
        SELECT AS STRUCT product.v2ProductName
        FROM UNNEST(hits) AS hit
        JOIN UNNEST(hit.product) AS product
        WHERE product.v2ProductName = 'Youtube Men’s Vintage Henley'
          AND hit.eCommerceAction.action_type = '6'
      ) AS purchased
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170723`
    UNION ALL
    SELECT fullVisitorId,
      ARRAY(
        SELECT AS STRUCT product.v2ProductName
        FROM UNNEST(hits) AS hit
        JOIN UNNEST(hit.product) AS product
        WHERE product.v2ProductName = 'Youtube Men’s Vintage Henley'
          AND hit.eCommerceAction.action_type = '6'
      ) AS purchased
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170724`
    UNION ALL
    SELECT fullVisitorId,
      ARRAY(
        SELECT AS STRUCT product.v2ProductName
        FROM UNNEST(hits) AS hit
        JOIN UNNEST(hit.product) AS product
        WHERE product.v2ProductName = 'Youtube Men’s Vintage Henley'
          AND hit.eCommerceAction.action_type = '6'
      ) AS purchased
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170725`
    UNION ALL
    SELECT fullVisitorId,
      ARRAY(
        SELECT AS STRUCT product.v2ProductName
        FROM UNNEST(hits) AS hit
        JOIN UNNEST(hit.product) AS product
        WHERE product.v2ProductName = 'Youtube Men’s Vintage Henley'
          AND hit.eCommerceAction.action_type = '6'
      ) AS purchased
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170726`
    UNION ALL
    SELECT fullVisitorId,
      ARRAY(
        SELECT AS STRUCT product.v2ProductName
        FROM UNNEST(hits) AS hit
        JOIN UNNEST(hit.product) AS product
        WHERE product.v2ProductName = 'Youtube Men’s Vintage Henley'
          AND hit.eCommerceAction.action_type = '6'
      ) AS purchased
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170727`
    UNION ALL
    SELECT fullVisitorId,
      ARRAY(
        SELECT AS STRUCT product.v2ProductName
        FROM UNNEST(hits) AS hit
        JOIN UNNEST(hit.product) AS product
        WHERE product.v2ProductName = 'Youtube Men’s Vintage Henley'
          AND hit.eCommerceAction.action_type = '6'
      ) AS purchased
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170728`
    UNION ALL
    SELECT fullVisitorId,
      ARRAY(
        SELECT AS STRUCT product.v2ProductName
        FROM UNNEST(hits) AS hit
        JOIN UNNEST(hit.product) AS product
        WHERE product.v2ProductName = 'Youtube Men’s Vintage Henley'
          AND hit.eCommerceAction.action_type = '6'
      ) AS purchased
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170729`
    UNION ALL
    SELECT fullVisitorId,
      ARRAY(
        SELECT AS STRUCT product.v2ProductName
        FROM UNNEST(hits) AS hit
        JOIN UNNEST(hit.product) AS product
        WHERE product.v2ProductName = 'Youtube Men’s Vintage Henley'
          AND hit.eCommerceAction.action_type = '6'
      ) AS purchased
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170730`
    UNION ALL
    SELECT fullVisitorId,
      ARRAY(
        SELECT AS STRUCT product.v2ProductName
        FROM UNNEST(hits) AS hit
        JOIN UNNEST(hit.product) AS product
        WHERE product.v2ProductName = 'Youtube Men’s Vintage Henley'
          AND hit.eCommerceAction.action_type = '6'
      ) AS purchased
    FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170731`
  )
  WHERE ARRAY_LENGTH(purchased) > 0
)
SELECT
  s.fullVisitorId,
  s.date,
  s.visitId,
  product.v2ProductName AS productName,
  product.productSKU,
  product.productQuantity,
  product.productRevenue
FROM (
  SELECT *
  FROM `bigquery-public-data.google_analytics_sample.ga_sessions_20170701`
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
JOIN buyers b ON s.fullVisitorId = b.fullVisitorId
CROSS JOIN UNNEST(s.hits) AS hit
JOIN UNNEST(hit.product) AS product
WHERE hit.eCommerceAction.action_type = '6'