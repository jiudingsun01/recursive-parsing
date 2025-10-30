WITH feb_sessions AS (
  SELECT
    fullVisitorId,
    date,
    visitStartTime,
    device.deviceCategory,
    SAFE_CAST(totals.transactions AS INT64) AS transactions
  FROM
    `bigquery-public-data.google_analytics_sample.ga_sessions_20170201`
  UNION ALL
  SELECT
    fullVisitorId,
    date,
    visitStartTime,
    device.deviceCategory,
    SAFE_CAST(totals.transactions AS INT64) AS transactions
  FROM
    `bigquery-public-data.google_analytics_sample.ga_sessions_20170202`
  UNION ALL
  SELECT
    fullVisitorId,
    date,
    visitStartTime,
    device.deviceCategory,
    SAFE_CAST(totals.transactions AS INT64) AS transactions
  FROM
    `bigquery-public-data.google_analytics_sample.ga_sessions_20170203`
  UNION ALL
  SELECT
    fullVisitorId,
    date,
    visitStartTime,
    device.deviceCategory,
    SAFE_CAST(totals.transactions AS INT64) AS transactions
  FROM
    `bigquery-public-data.google_analytics_sample.ga_sessions_20170204`
  UNION ALL
  SELECT
    fullVisitorId,
    date,
    visitStartTime,
    device.deviceCategory,
    SAFE_CAST(totals.transactions AS INT64) AS transactions
  FROM
    `bigquery-public-data.google_analytics_sample.ga_sessions_20170205`
  UNION ALL
  SELECT
    fullVisitorId,
    date,
    visitStartTime,
    device.deviceCategory,
    SAFE_CAST(totals.transactions AS INT64) AS transactions
  FROM
    `bigquery-public-data.google_analytics_sample.ga_sessions_20170206`
  UNION ALL
  SELECT
    fullVisitorId,
    date,
    visitStartTime,
    device.deviceCategory,
    SAFE_CAST(totals.transactions AS INT64) AS transactions
  FROM
    `bigquery-public-data.google_analytics_sample.ga_sessions_20170207`
  UNION ALL
  SELECT
    fullVisitorId,
    date,
    visitStartTime,
    device.deviceCategory,
    SAFE_CAST(totals.transactions AS INT64) AS transactions
  FROM
    `bigquery-public-data.google_analytics_sample.ga_sessions_20170208`
  UNION ALL
  SELECT
    fullVisitorId,
    date,
    visitStartTime,
    device.deviceCategory,
    SAFE_CAST(totals.transactions AS INT64) AS transactions
  FROM
    `bigquery-public-data.google_analytics_sample.ga_sessions_20170209`
  UNION ALL
  SELECT
    fullVisitorId,
    date,
    visitStartTime,
    device.deviceCategory,
    SAFE_CAST(totals.transactions AS INT64) AS transactions
  FROM
    `bigquery-public-data.google_analytics_sample.ga_sessions_20170210`
  UNION ALL
  SELECT
    fullVisitorId,
    date,
    visitStartTime,
    device.deviceCategory,
    SAFE_CAST(totals.transactions AS INT64) AS transactions
  FROM
    `bigquery-public-data.google_analytics_sample.ga_sessions_20170211`
  UNION ALL
  SELECT
    fullVisitorId,
    date,
    visitStartTime,
    device.deviceCategory,
    SAFE_CAST(totals.transactions AS INT64) AS transactions
  FROM
    `bigquery-public-data.google_analytics_sample.ga_sessions_20170212`
  UNION ALL
  SELECT
    fullVisitorId,
    date,
    visitStartTime,
    device.deviceCategory,
    SAFE_CAST(totals.transactions AS INT64) AS transactions
  FROM
    `bigquery-public-data.google_analytics_sample.ga_sessions_20170213`
  UNION ALL
  SELECT
    fullVisitorId,
    date,
    visitStartTime,
    device.deviceCategory,
    SAFE_CAST(totals.transactions AS INT64) AS transactions
  FROM
    `bigquery-public-data.google_analytics_sample.ga_sessions_20170214`
  UNION ALL
  SELECT
    fullVisitorId,
    date,
    visitStartTime,
    device.deviceCategory,
    SAFE_CAST(totals.transactions AS INT64) AS transactions
  FROM
    `bigquery-public-data.google_analytics_sample.ga_sessions_20170215`
  UNION ALL
  SELECT
    fullVisitorId,
    date,
    visitStartTime,
    device.deviceCategory,
    SAFE_CAST(totals.transactions AS INT64) AS transactions
  FROM
    `bigquery-public-data.google_analytics_sample.ga_sessions_20170216`
  UNION ALL
  SELECT
    fullVisitorId,
    date,
    visitStartTime,
    device.deviceCategory,
    SAFE_CAST(totals.transactions AS INT64) AS transactions
  FROM
    `bigquery-public-data.google_analytics_sample.ga_sessions_20170217`
  UNION ALL
  SELECT
    fullVisitorId,
    date,
    visitStartTime,
    device.deviceCategory,
    SAFE_CAST(totals.transactions AS INT64) AS transactions
  FROM
    `bigquery-public-data.google_analytics_sample.ga_sessions_20170218`
  UNION ALL
  SELECT
    fullVisitorId,
    date,
    visitStartTime,
    device.deviceCategory,
    SAFE_CAST(totals.transactions AS INT64) AS transactions
  FROM
    `bigquery-public-data.google_analytics_sample.ga_sessions_20170219`
  UNION ALL
  SELECT
    fullVisitorId,
    date,
    visitStartTime,
    device.deviceCategory,
    SAFE_CAST(totals.transactions AS INT64) AS transactions
  FROM
    `bigquery-public-data.google_analytics_sample.ga_sessions_20170220`
  UNION ALL
  SELECT
    fullVisitorId,
    date,
    visitStartTime,
    device.deviceCategory,
    SAFE_CAST(totals.transactions AS INT64) AS transactions
  FROM
    `bigquery-public-data.google_analytics_sample.ga_sessions_20170221`
  UNION ALL
  SELECT
    fullVisitorId,
    date,
    visitStartTime,
    device.deviceCategory,
    SAFE_CAST(totals.transactions AS INT64) AS transactions
  FROM
    `bigquery-public-data.google_analytics_sample.ga_sessions_20170222`
  UNION ALL
  SELECT
    fullVisitorId,
    date,
    visitStartTime,
    device.deviceCategory,
    SAFE_CAST(totals.transactions AS INT64) AS transactions
  FROM
    `bigquery-public-data.google_analytics_sample.ga_sessions_20170223`
  UNION ALL
  SELECT
    fullVisitorId,
    date,
    visitStartTime,
    device.deviceCategory,
    SAFE_CAST(totals.transactions AS INT64) AS transactions
  FROM
    `bigquery-public-data.google_analytics_sample.ga_sessions_20170224`
  UNION ALL
  SELECT
    fullVisitorId,
    date,
    visitStartTime,
    device.deviceCategory,
    SAFE_CAST(totals.transactions AS INT64) AS transactions
  FROM
    `bigquery-public-data.google_analytics_sample.ga_sessions_20170225`
  UNION ALL
  SELECT
    fullVisitorId,
    date,
    visitStartTime,
    device.deviceCategory,
    SAFE_CAST(totals.transactions AS INT64) AS transactions
  FROM
    `bigquery-public-data.google_analytics_sample.ga_sessions_20170226`
  UNION ALL
  SELECT
    fullVisitorId,
    date,
    visitStartTime,
    device.deviceCategory,
    SAFE_CAST(totals.transactions AS INT64) AS transactions
  FROM
    `bigquery-public-data.google_analytics_sample.ga_sessions_20170227`
  UNION ALL
  SELECT
    fullVisitorId,
    date,
    visitStartTime,
    device.deviceCategory,
    SAFE_CAST(totals.transactions AS INT64) AS transactions
  FROM
    `bigquery-public-data.google_analytics_sample.ga_sessions_20170228`
),
first_visit AS (
  SELECT
    fullVisitorId,
    MIN(date) AS first_visit_date
  FROM
    feb_sessions
  GROUP BY
    fullVisitorId
),
first_transaction_session AS (
  SELECT
    fullVisitorId,
    date AS first_transaction_date,
    deviceCategory
  FROM (
    SELECT
      fullVisitorId,
      date,
      deviceCategory,
      visitStartTime,
      ROW_NUMBER() OVER (PARTITION BY fullVisitorId ORDER BY visitStartTime ASC) AS rn
    FROM
      feb_sessions
    WHERE
      transactions > 0
  )
  WHERE rn = 1
)
SELECT
  fts.fullVisitorId,
  fv.first_visit_date,
  fts.first_transaction_date,
  fts.deviceCategory AS first_transaction_deviceCategory
FROM
  first_transaction_session fts
JOIN
  first_visit fv
ON
  fts.fullVisitorId = fv.fullVisitorId
ORDER BY
  fts.fullVisitorId