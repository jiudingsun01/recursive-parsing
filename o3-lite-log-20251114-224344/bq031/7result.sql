/*  Daily weather (°C, cm, m/s) for Rochester, NY
    with 8-day moving averages and lag-difference columns
    Period: 2019-01-01 … 2019-03-31   */

WITH rochester_stations AS (      -- Rochester, New York GSOD stations
  SELECT
    usaf AS stn,
    wban
  FROM `bigquery-public-data.noaa_gsod.stations`
  WHERE country = 'US'
    AND state   = 'NY'
    AND LOWER(name) LIKE '%rochester%'
),

raw AS (                          -- raw daily rows for those stations
  SELECT
    PARSE_DATE('%Y%m%d', CONCAT(year, LPAD(mo,2,'0'), LPAD(da,2,'0'))) AS dt,
    SAFE_CAST(temp AS FLOAT64) AS temp_f,     -- °F
    SAFE_CAST(prcp AS FLOAT64) AS prcp_in,    -- inches
    SAFE_CAST(wdsp AS FLOAT64) AS wdsp_kt     -- knots
  FROM `bigquery-public-data.noaa_gsod.gsod2019` g
  JOIN rochester_stations s
    ON g.stn = s.stn
   AND g.wban = s.wban
  WHERE CONCAT(year,'-',LPAD(mo,2,'0'),'-',LPAD(da,2,'0'))
        BETWEEN '2019-01-01' AND '2019-03-31'
),

converted AS (                    -- convert units & handle sentinels
  SELECT
    dt,
    IF(temp_f  = 9999.9 OR temp_f  IS NULL, NULL, (temp_f - 32) * 5/9)   AS temp_c,   -- °C
    IF(prcp_in =  99.99 OR prcp_in IS NULL, NULL, prcp_in * 2.54)        AS prcp_cm,  -- cm
    IF(wdsp_kt = 999.9  OR wdsp_kt IS NULL, NULL, wdsp_kt * 0.514444)    AS wind_mps  -- m/s
  FROM raw
),

daily AS (                        -- ensure every calendar day is present
  SELECT
    gen_dt AS dt,
    ROUND(AVG(c.temp_c)  ,1) AS temp_c,
    ROUND(AVG(c.prcp_cm) ,1) AS prcp_cm,
    ROUND(AVG(c.wind_mps),1) AS wind_mps
  FROM UNNEST(GENERATE_DATE_ARRAY('2019-01-01','2019-03-31')) AS gen_dt
  LEFT JOIN converted c
    ON c.dt = gen_dt
  GROUP BY gen_dt
),

ma AS (                            -- 8-day moving averages (current + 7 prior)
  SELECT
    dt,
    temp_c,
    prcp_cm,
    wind_mps,
    ROUND(AVG(temp_c)  OVER (ORDER BY dt ROWS BETWEEN 7 PRECEDING AND CURRENT ROW),1) AS temp_ma8,
    ROUND(AVG(prcp_cm) OVER (ORDER BY dt ROWS BETWEEN 7 PRECEDING AND CURRENT ROW),1) AS prcp_ma8,
    ROUND(AVG(wind_mps)OVER (ORDER BY dt ROWS BETWEEN 7 PRECEDING AND CURRENT ROW),1) AS wind_ma8
  FROM daily
)

SELECT
  dt                                              AS date,
  temp_c, prcp_cm, wind_mps,
  temp_ma8, prcp_ma8, wind_ma8,

  -- differences between today’s MA and MA lagged 1-8 days (temperature)
  ROUND(temp_ma8 - LAG(temp_ma8,1) OVER(ORDER BY dt),1) AS temp_ma8_diff_lag1,
  ROUND(temp_ma8 - LAG(temp_ma8,2) OVER(ORDER BY dt),1) AS temp_ma8_diff_lag2,
  ROUND(temp_ma8 - LAG(temp_ma8,3) OVER(ORDER BY dt),1) AS temp_ma8_diff_lag3,
  ROUND(temp_ma8 - LAG(temp_ma8,4) OVER(ORDER BY dt),1) AS temp_ma8_diff_lag4,
  ROUND(temp_ma8 - LAG(temp_ma8,5) OVER(ORDER BY dt),1) AS temp_ma8_diff_lag5,
  ROUND(temp_ma8 - LAG(temp_ma8,6) OVER(ORDER BY dt),1) AS temp_ma8_diff_lag6,
  ROUND(temp_ma8 - LAG(temp_ma8,7) OVER(ORDER BY dt),1) AS temp_ma8_diff_lag7,
  ROUND(temp_ma8 - LAG(temp_ma8,8) OVER(ORDER BY dt),1) AS temp_ma8_diff_lag8,

  -- precipitation MA differences
  ROUND(prcp_ma8 - LAG(prcp_ma8,1) OVER(ORDER BY dt),1) AS prcp_ma8_diff_lag1,
  ROUND(prcp_ma8 - LAG(prcp_ma8,2) OVER(ORDER BY dt),1) AS prcp_ma8_diff_lag2,
  ROUND(prcp_ma8 - LAG(prcp_ma8,3) OVER(ORDER BY dt),1) AS prcp_ma8_diff_lag3,
  ROUND(prcp_ma8 - LAG(prcp_ma8,4) OVER(ORDER BY dt),1) AS prcp_ma8_diff_lag4,
  ROUND(prcp_ma8 - LAG(prcp_ma8,5) OVER(ORDER BY dt),1) AS prcp_ma8_diff_lag5,
  ROUND(prcp_ma8 - LAG(prcp_ma8,6) OVER(ORDER BY dt),1) AS prcp_ma8_diff_lag6,
  ROUND(prcp_ma8 - LAG(prcp_ma8,7) OVER(ORDER BY dt),1) AS prcp_ma8_diff_lag7,
  ROUND(prcp_ma8 - LAG(prcp_ma8,8) OVER(ORDER BY dt),1) AS prcp_ma8_diff_lag8,

  -- wind-speed MA differences
  ROUND(wind_ma8 - LAG(wind_ma8,1) OVER(ORDER BY dt),1) AS wind_ma8_diff_lag1,
  ROUND(wind_ma8 - LAG(wind_ma8,2) OVER(ORDER BY dt),1) AS wind_ma8_diff_lag2,
  ROUND(wind_ma8 - LAG(wind_ma8,3) OVER(ORDER BY dt),1) AS wind_ma8_diff_lag3,
  ROUND(wind_ma8 - LAG(wind_ma8,4) OVER(ORDER BY dt),1) AS wind_ma8_diff_lag4,
  ROUND(wind_ma8 - LAG(wind_ma8,5) OVER(ORDER BY dt),1) AS wind_ma8_diff_lag5,
  ROUND(wind_ma8 - LAG(wind_ma8,6) OVER(ORDER BY dt),1) AS wind_ma8_diff_lag6,
  ROUND(wind_ma8 - LAG(wind_ma8,7) OVER(ORDER BY dt),1) AS wind_ma8_diff_lag7,
  ROUND(wind_ma8 - LAG(wind_ma8,8) OVER(ORDER BY dt),1) AS wind_ma8_diff_lag8

FROM ma
WHERE dt >= '2019-01-09'                  -- first day with a full 8-day window
ORDER BY dt;