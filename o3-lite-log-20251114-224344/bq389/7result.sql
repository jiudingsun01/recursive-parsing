/*  Monthly-average pollutant levels in California (2020)
    – SO2 values multiplied by 10
    – Lead values multiplied by 100                                    */

WITH
-- PM10 (daily summary, 2020 shard)
pm10 AS (
  SELECT
    EXTRACT(MONTH FROM date_local) AS month,
    AVG(arithmetic_mean)           AS pm10_avg
  FROM `bigquery-public-data.epa_historical_air_quality.pm10_daily_summary*`
  WHERE _TABLE_SUFFIX = '2020'         -- use only 2020 shard
    AND state_code = '06'              -- California
  GROUP BY month
),

-- PM2.5  FRM (daily summary, 2020 shard)
pm25_frm AS (
  SELECT
    EXTRACT(MONTH FROM date_local) AS month,
    AVG(arithmetic_mean)           AS pm25_frm_avg
  FROM `bigquery-public-data.epa_historical_air_quality.pm25_frm_daily_summary*`
  WHERE _TABLE_SUFFIX = '2020'
    AND state_code = '06'
  GROUP BY month
),

-- PM2.5  non-FRM (daily summary, 2020 shard)
pm25_nonfrm AS (
  SELECT
    EXTRACT(MONTH FROM date_local) AS month,
    AVG(arithmetic_mean)           AS pm25_nonfrm_avg
  FROM `bigquery-public-data.epa_historical_air_quality.pm25_nonfrm_daily_summary*`
  WHERE _TABLE_SUFFIX = '2020'
    AND state_code = '06'
  GROUP BY month
),

-- VOC (daily summary, 2020 shard)
voc AS (
  SELECT
    EXTRACT(MONTH FROM date_local) AS month,
    AVG(arithmetic_mean)           AS voc_avg
  FROM `bigquery-public-data.epa_historical_air_quality.voc_daily_summary*`
  WHERE _TABLE_SUFFIX = '2020'
    AND state_code = '06'
  GROUP BY month
),

-- SO2 (daily summary, 2020 shard) – scaled ×10
so2 AS (
  SELECT
    EXTRACT(MONTH FROM date_local) AS month,
    AVG(arithmetic_mean) * 10      AS so2_avg_scaled
  FROM `bigquery-public-data.epa_historical_air_quality.so2_daily_summary*`
  WHERE _TABLE_SUFFIX = '2020'
    AND state_code = '06'
  GROUP BY month
),

-- Lead (daily summary, 2020 shard) – scaled ×100
lead AS (
  SELECT
    EXTRACT(MONTH FROM date_local) AS month,
    AVG(arithmetic_mean) * 100     AS lead_avg_scaled
  FROM `bigquery-public-data.epa_historical_air_quality.lead_daily_summary*`
  WHERE _TABLE_SUFFIX = '2020'
    AND state_code = '06'
  GROUP BY month
)

SELECT
  m                                     AS month,
  ROUND(pm10.pm10_avg,            4)    AS pm10_avg,
  ROUND(pm25_frm.pm25_frm_avg,    4)    AS pm25_frm_avg,
  ROUND(pm25_nonfrm.pm25_nonfrm_avg,4)  AS pm25_nonfrm_avg,
  ROUND(voc.voc_avg,              4)    AS voc_avg,
  ROUND(so2.so2_avg_scaled,       4)    AS so2_avg_scaled,
  ROUND(lead.lead_avg_scaled,     4)    AS lead_avg_scaled
FROM UNNEST(GENERATE_ARRAY(1,12)) AS m
LEFT JOIN pm10        ON pm10.month        = m
LEFT JOIN pm25_frm    ON pm25_frm.month    = m
LEFT JOIN pm25_nonfrm ON pm25_nonfrm.month = m
LEFT JOIN voc         ON voc.month         = m
LEFT JOIN so2         ON so2.month         = m
LEFT JOIN lead        ON lead.month        = m
ORDER BY m;