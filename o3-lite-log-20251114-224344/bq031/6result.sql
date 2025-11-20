/*  Daily weather for Rochester, NY (GSOD), 1 Jan – 31 Mar 2019
    • Temperature °C, Precipitation cm, Wind m s-1
    • 8-day moving averages
    • Differences between today’s 8-day MA and MAs lagged 1-8 days
    • Output starts 9 Jan 2019 (first complete 8-day window)
*/

WITH
-- 1. Rochester-NY stations active in 2019
rochester_stations AS (
  SELECT
    usaf,
    wban
  FROM `bigquery-public-data.noaa_gsod.stations`
  WHERE state = 'NY'
    AND UPPER(name) LIKE '%ROCHESTER%'
    AND SAFE_CAST(`begin` AS INT64) <= 20190101
    AND SAFE_CAST(`end`   AS INT64) >= 20190331
),

-- 2. GSOD 2019 daily data for those stations, Jan–Mar
gsod AS (
  SELECT
    DATE(CAST(year AS INT64), CAST(mo AS INT64), CAST(da AS INT64)) AS obs_date,
    SAFE_CAST(temp  AS FLOAT64)  AS temp_f,
    SAFE_CAST(prcp  AS FLOAT64)  AS prcp_in,
    SAFE_CAST(wdsp  AS FLOAT64)  AS wdsp_kts
  FROM `bigquery-public-data.noaa_gsod.gsod2019` g
  JOIN rochester_stations s
    ON g.stn = s.usaf
   AND g.wban = s.wban
  WHERE DATE(CAST(year AS INT64), CAST(mo AS INT64), CAST(da AS INT64))
        BETWEEN '2019-01-01' AND '2019-03-31'
),

-- 3. Unit conversion & cleaning
daily AS (
  SELECT
    obs_date,
    ROUND((temp_f - 32) * 5/9, 1) AS temp_c,
    ROUND(
      CASE WHEN prcp_in >= 99 THEN NULL
           ELSE prcp_in * 2.54 END
    , 1)                           AS prcp_cm,
    ROUND(
      CASE WHEN wdsp_kts >= 999 THEN NULL
           ELSE wdsp_kts * 0.514444 END
    , 1)                           AS wind_mps
  FROM gsod
),

-- 4. 8-day moving averages
ma8 AS (
  SELECT
    *,
    ROUND(AVG(temp_c)  OVER win, 1) AS temp_ma8,
    ROUND(AVG(prcp_cm) OVER win, 1) AS prcp_ma8,
    ROUND(AVG(wind_mps)OVER win, 1) AS wind_ma8
  FROM daily
  WINDOW win AS (ORDER BY obs_date ROWS BETWEEN 7 PRECEDING AND CURRENT ROW)
)

SELECT
  obs_date,

  -- daily values
  temp_c,
  prcp_cm,
  wind_mps,

  -- 8-day moving averages
  temp_ma8,
  prcp_ma8,
  wind_ma8,

  -- differences of moving averages (lags 1-8)
  ROUND(temp_ma8 - LAG(temp_ma8, 1) OVER (ORDER BY obs_date), 1) AS temp_ma8_diff_lag1,
  ROUND(temp_ma8 - LAG(temp_ma8, 2) OVER (ORDER BY obs_date), 1) AS temp_ma8_diff_lag2,
  ROUND(temp_ma8 - LAG(temp_ma8, 3) OVER (ORDER BY obs_date), 1) AS temp_ma8_diff_lag3,
  ROUND(temp_ma8 - LAG(temp_ma8, 4) OVER (ORDER BY obs_date), 1) AS temp_ma8_diff_lag4,
  ROUND(temp_ma8 - LAG(temp_ma8, 5) OVER (ORDER BY obs_date), 1) AS temp_ma8_diff_lag5,
  ROUND(temp_ma8 - LAG(temp_ma8, 6) OVER (ORDER BY obs_date), 1) AS temp_ma8_diff_lag6,
  ROUND(temp_ma8 - LAG(temp_ma8, 7) OVER (ORDER BY obs_date), 1) AS temp_ma8_diff_lag7,
  ROUND(temp_ma8 - LAG(temp_ma8, 8) OVER (ORDER BY obs_date), 1) AS temp_ma8_diff_lag8,

  ROUND(prcp_ma8 - LAG(prcp_ma8, 1) OVER (ORDER BY obs_date), 1) AS prcp_ma8_diff_lag1,
  ROUND(prcp_ma8 - LAG(prcp_ma8, 2) OVER (ORDER BY obs_date), 1) AS prcp_ma8_diff_lag2,
  ROUND(prcp_ma8 - LAG(prcp_ma8, 3) OVER (ORDER BY obs_date), 1) AS prcp_ma8_diff_lag3,
  ROUND(prcp_ma8 - LAG(prcp_ma8, 4) OVER (ORDER BY obs_date), 1) AS prcp_ma8_diff_lag4,
  ROUND(prcp_ma8 - LAG(prcp_ma8, 5) OVER (ORDER BY obs_date), 1) AS prcp_ma8_diff_lag5,
  ROUND(prcp_ma8 - LAG(prcp_ma8, 6) OVER (ORDER BY obs_date), 1) AS prcp_ma8_diff_lag6,
  ROUND(prcp_ma8 - LAG(prcp_ma8, 7) OVER (ORDER BY obs_date), 1) AS prcp_ma8_diff_lag7,
  ROUND(prcp_ma8 - LAG(prcp_ma8, 8) OVER (ORDER BY obs_date), 1) AS prcp_ma8_diff_lag8,

  ROUND(wind_ma8 - LAG(wind_ma8, 1) OVER (ORDER BY obs_date), 1) AS wind_ma8_diff_lag1,
  ROUND(wind_ma8 - LAG(wind_ma8, 2) OVER (ORDER BY obs_date), 1) AS wind_ma8_diff_lag2,
  ROUND(wind_ma8 - LAG(wind_ma8, 3) OVER (ORDER BY obs_date), 1) AS wind_ma8_diff_lag3,
  ROUND(wind_ma8 - LAG(wind_ma8, 4) OVER (ORDER BY obs_date), 1) AS wind_ma8_diff_lag4,
  ROUND(wind_ma8 - LAG(wind_ma8, 5) OVER (ORDER BY obs_date), 1) AS wind_ma8_diff_lag5,
  ROUND(wind_ma8 - LAG(wind_ma8, 6) OVER (ORDER BY obs_date), 1) AS wind_ma8_diff_lag6,
  ROUND(wind_ma8 - LAG(wind_ma8, 7) OVER (ORDER BY obs_date), 1) AS wind_ma8_diff_lag7,
  ROUND(wind_ma8 - LAG(wind_ma8, 8) OVER (ORDER BY obs_date), 1) AS wind_ma8_diff_lag8

FROM ma8
WHERE obs_date BETWEEN '2019-01-09' AND '2019-03-31'
ORDER BY obs_date;