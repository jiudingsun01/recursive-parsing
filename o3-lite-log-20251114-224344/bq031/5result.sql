-- Daily weather for Rochester (NY) with 8-day moving averages and their day-to-day changes
WITH roc_station AS (   -- Rochester, New York stations
  SELECT DISTINCT usaf, wban
  FROM `bigquery-public-data.noaa_gsod.stations`
  WHERE UPPER(name) LIKE '%ROCHESTER%'        -- station name
    AND state = 'NY'                          -- New York
),
raw AS (        -- raw 2019 daily data for the Rochester station(s)
  SELECT
    DATE(CONCAT(year,'-',mo,'-',da))                                           AS obs_date,
    SAFE_CAST(temp  AS FLOAT64)   AS temp_f,
    SAFE_CAST(prcp  AS FLOAT64)   AS prcp_in,
    SAFE_CAST(wdsp  AS FLOAT64)   AS wdsp_kt
  FROM `bigquery-public-data.noaa_gsod.gsod2019` g
  JOIN roc_station s
    ON g.stn  = s.usaf
   AND g.wban = s.wban
  WHERE DATE(CONCAT(year,'-',mo,'-',da)) BETWEEN '2019-01-01' AND '2019-03-31'
),
clean AS (      -- convert units & set missing values to NULL
  SELECT
    obs_date,
    CASE WHEN temp_f  >= 9999 THEN NULL ELSE (temp_f - 32) * 5/9           END AS temp_c,   -- °C
    CASE WHEN prcp_in >=   99 THEN NULL ELSE prcp_in * 2.54                END AS prcp_cm,  -- cm
    CASE WHEN wdsp_kt >=  999 THEN NULL ELSE wdsp_kt * 0.514444            END AS wdsp_ms   -- m/s
  FROM raw
),
with_ma AS (    -- 8-day moving averages (current day + 7 previous)
  SELECT
    *,
    AVG(temp_c ) OVER win AS temp_c_ma8,
    AVG(prcp_cm) OVER win AS prcp_cm_ma8,
    AVG(wdsp_ms) OVER win AS wdsp_ms_ma8
  FROM clean
  WINDOW win AS (ORDER BY obs_date ROWS BETWEEN 7 PRECEDING AND CURRENT ROW)
),
with_lags AS (  -- differences between today’s MA and MA from 1-8 days ago
  SELECT
    *,
    -- temperature differences
    temp_c_ma8 - LAG(temp_c_ma8,1) OVER(ORDER BY obs_date)  AS temp_c_diff_lag1,
    temp_c_ma8 - LAG(temp_c_ma8,2) OVER(ORDER BY obs_date)  AS temp_c_diff_lag2,
    temp_c_ma8 - LAG(temp_c_ma8,3) OVER(ORDER BY obs_date)  AS temp_c_diff_lag3,
    temp_c_ma8 - LAG(temp_c_ma8,4) OVER(ORDER BY obs_date)  AS temp_c_diff_lag4,
    temp_c_ma8 - LAG(temp_c_ma8,5) OVER(ORDER BY obs_date)  AS temp_c_diff_lag5,
    temp_c_ma8 - LAG(temp_c_ma8,6) OVER(ORDER BY obs_date)  AS temp_c_diff_lag6,
    temp_c_ma8 - LAG(temp_c_ma8,7) OVER(ORDER BY obs_date)  AS temp_c_diff_lag7,
    temp_c_ma8 - LAG(temp_c_ma8,8) OVER(ORDER BY obs_date)  AS temp_c_diff_lag8,

    -- precipitation differences
    prcp_cm_ma8 - LAG(prcp_cm_ma8,1) OVER(ORDER BY obs_date) AS prcp_cm_diff_lag1,
    prcp_cm_ma8 - LAG(prcp_cm_ma8,2) OVER(ORDER BY obs_date) AS prcp_cm_diff_lag2,
    prcp_cm_ma8 - LAG(prcp_cm_ma8,3) OVER(ORDER BY obs_date) AS prcp_cm_diff_lag3,
    prcp_cm_ma8 - LAG(prcp_cm_ma8,4) OVER(ORDER BY obs_date) AS prcp_cm_diff_lag4,
    prcp_cm_ma8 - LAG(prcp_cm_ma8,5) OVER(ORDER BY obs_date) AS prcp_cm_diff_lag5,
    prcp_cm_ma8 - LAG(prcp_cm_ma8,6) OVER(ORDER BY obs_date) AS prcp_cm_diff_lag6,
    prcp_cm_ma8 - LAG(prcp_cm_ma8,7) OVER(ORDER BY obs_date) AS prcp_cm_diff_lag7,
    prcp_cm_ma8 - LAG(prcp_cm_ma8,8) OVER(ORDER BY obs_date) AS prcp_cm_diff_lag8,

    -- wind-speed differences
    wdsp_ms_ma8 - LAG(wdsp_ms_ma8,1) OVER(ORDER BY obs_date) AS wdsp_ms_diff_lag1,
    wdsp_ms_ma8 - LAG(wdsp_ms_ma8,2) OVER(ORDER BY obs_date) AS wdsp_ms_diff_lag2,
    wdsp_ms_ma8 - LAG(wdsp_ms_ma8,3) OVER(ORDER BY obs_date) AS wdsp_ms_diff_lag3,
    wdsp_ms_ma8 - LAG(wdsp_ms_ma8,4) OVER(ORDER BY obs_date) AS wdsp_ms_diff_lag4,
    wdsp_ms_ma8 - LAG(wdsp_ms_ma8,5) OVER(ORDER BY obs_date) AS wdsp_ms_diff_lag5,
    wdsp_ms_ma8 - LAG(wdsp_ms_ma8,6) OVER(ORDER BY obs_date) AS wdsp_ms_diff_lag6,
    wdsp_ms_ma8 - LAG(wdsp_ms_ma8,7) OVER(ORDER BY obs_date) AS wdsp_ms_diff_lag7,
    wdsp_ms_ma8 - LAG(wdsp_ms_ma8,8) OVER(ORDER BY obs_date) AS wdsp_ms_diff_lag8
  FROM with_ma
)
SELECT
  obs_date                                                             AS date,
  ROUND(temp_c,      1) AS temp_c,
  ROUND(prcp_cm,     1) AS prcp_cm,
  ROUND(wdsp_ms,     1) AS wdsp_ms,

  ROUND(temp_c_ma8,  1) AS temp_c_ma8,
  ROUND(prcp_cm_ma8, 1) AS prcp_cm_ma8,
  ROUND(wdsp_ms_ma8, 1) AS wdsp_ms_ma8,

  ROUND(temp_c_diff_lag1,1) AS temp_c_diff_lag1,
  ROUND(temp_c_diff_lag2,1) AS temp_c_diff_lag2,
  ROUND(temp_c_diff_lag3,1) AS temp_c_diff_lag3,
  ROUND(temp_c_diff_lag4,1) AS temp_c_diff_lag4,
  ROUND(temp_c_diff_lag5,1) AS temp_c_diff_lag5,
  ROUND(temp_c_diff_lag6,1) AS temp_c_diff_lag6,
  ROUND(temp_c_diff_lag7,1) AS temp_c_diff_lag7,
  ROUND(temp_c_diff_lag8,1) AS temp_c_diff_lag8,

  ROUND(prcp_cm_diff_lag1,1) AS prcp_cm_diff_lag1,
  ROUND(prcp_cm_diff_lag2,1) AS prcp_cm_diff_lag2,
  ROUND(prcp_cm_diff_lag3,1) AS prcp_cm_diff_lag3,
  ROUND(prcp_cm_diff_lag4,1) AS prcp_cm_diff_lag4,
  ROUND(prcp_cm_diff_lag5,1) AS prcp_cm_diff_lag5,
  ROUND(prcp_cm_diff_lag6,1) AS prcp_cm_diff_lag6,
  ROUND(prcp_cm_diff_lag7,1) AS prcp_cm_diff_lag7,
  ROUND(prcp_cm_diff_lag8,1) AS prcp_cm_diff_lag8,

  ROUND(wdsp_ms_diff_lag1,1) AS wdsp_ms_diff_lag1,
  ROUND(wdsp_ms_diff_lag2,1) AS wdsp_ms_diff_lag2,
  ROUND(wdsp_ms_diff_lag3,1) AS wdsp_ms_diff_lag3,
  ROUND(wdsp_ms_diff_lag4,1) AS wdsp_ms_diff_lag4,
  ROUND(wdsp_ms_diff_lag5,1) AS wdsp_ms_diff_lag5,
  ROUND(wdsp_ms_diff_lag6,1) AS wdsp_ms_diff_lag6,
  ROUND(wdsp_ms_diff_lag7,1) AS wdsp_ms_diff_lag7,
  ROUND(wdsp_ms_diff_lag8,1) AS wdsp_ms_diff_lag8
FROM with_lags
WHERE obs_date >= '2019-01-09'          -- first day with a full 8-day window
ORDER BY obs_date;