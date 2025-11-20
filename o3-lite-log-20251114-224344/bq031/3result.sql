/*  Daily weather for Rochester, NY (Jan 1 – Mar 31 2019)
    – mean temperature [°C], precipitation [cm], wind speed [m s-¹]
    – 8-day moving averages for each variable
    – differences between today’s 8-day MA and the MA from 1-8 days ago
    Values are rounded to one decimal; output begins 2019-01-09
*/
WITH rochester_stations AS (           -- Rochester, New York stations
  SELECT
    usaf ,
    wban
  FROM `bigquery-public-data.noaa_gsod.stations`
  WHERE UPPER(name) LIKE '%ROCHESTER%'
        AND state = 'NY'
        AND country = 'US'
),
daily AS (                             -- convert units & keep desired dates
  SELECT
    DATE(CONCAT(year, '-', LPAD(mo,2,'0'), '-', LPAD(da,2,'0')))       AS obs_date,
    (temp - 32) * 5.0/9                                                 AS temp_c ,
    CASE WHEN prcp = 99.99 THEN NULL ELSE prcp * 2.54 END              AS prcp_cm,
    CASE
      WHEN SAFE_CAST(wdsp AS FLOAT64) = 999.9 THEN NULL
      ELSE SAFE_CAST(wdsp AS FLOAT64) * 0.514444
    END                                                                AS wind_ms
  FROM `bigquery-public-data.noaa_gsod.gsod2019` g
  JOIN rochester_stations r
    ON g.stn  = r.usaf
   AND g.wban = r.wban
  WHERE DATE(CONCAT(year,'-',LPAD(mo,2,'0'),'-',LPAD(da,2,'0')))
        BETWEEN '2019-01-01' AND '2019-03-31'
),
ma8 AS (                              -- 8-day moving averages
  SELECT
    obs_date,
    temp_c,
    prcp_cm,
    wind_ms,
    AVG(temp_c)  OVER (ORDER BY obs_date ROWS BETWEEN 7 PRECEDING AND CURRENT ROW) AS ma8_temp,
    AVG(prcp_cm) OVER (ORDER BY obs_date ROWS BETWEEN 7 PRECEDING AND CURRENT ROW) AS ma8_prcp,
    AVG(wind_ms) OVER (ORDER BY obs_date ROWS BETWEEN 7 PRECEDING AND CURRENT ROW) AS ma8_wind
  FROM daily
),
final AS (                            -- round and create lag-differences
  SELECT
    obs_date                                          ,
    ROUND(temp_c ,1)                                  AS temp_c ,
    ROUND(prcp_cm,1)                                  AS prcp_cm,
    ROUND(wind_ms,1)                                  AS wind_ms,
    ROUND(ma8_temp,1)                                 AS ma8_temp ,
    ROUND(ma8_prcp,1)                                 AS ma8_prcp,
    ROUND(ma8_wind,1)                                 AS ma8_wind,

    -- temperature MA differences
    ROUND(ma8_temp - LAG(ma8_temp,1) OVER w,1)  AS temp_ma_diff_lag1,
    ROUND(ma8_temp - LAG(ma8_temp,2) OVER w,1)  AS temp_ma_diff_lag2,
    ROUND(ma8_temp - LAG(ma8_temp,3) OVER w,1)  AS temp_ma_diff_lag3,
    ROUND(ma8_temp - LAG(ma8_temp,4) OVER w,1)  AS temp_ma_diff_lag4,
    ROUND(ma8_temp - LAG(ma8_temp,5) OVER w,1)  AS temp_ma_diff_lag5,
    ROUND(ma8_temp - LAG(ma8_temp,6) OVER w,1)  AS temp_ma_diff_lag6,
    ROUND(ma8_temp - LAG(ma8_temp,7) OVER w,1)  AS temp_ma_diff_lag7,
    ROUND(ma8_temp - LAG(ma8_temp,8) OVER w,1)  AS temp_ma_diff_lag8,

    -- precipitation MA differences
    ROUND(ma8_prcp - LAG(ma8_prcp,1) OVER w,1) AS prcp_ma_diff_lag1,
    ROUND(ma8_prcp - LAG(ma8_prcp,2) OVER w,1) AS prcp_ma_diff_lag2,
    ROUND(ma8_prcp - LAG(ma8_prcp,3) OVER w,1) AS prcp_ma_diff_lag3,
    ROUND(ma8_prcp - LAG(ma8_prcp,4) OVER w,1) AS prcp_ma_diff_lag4,
    ROUND(ma8_prcp - LAG(ma8_prcp,5) OVER w,1) AS prcp_ma_diff_lag5,
    ROUND(ma8_prcp - LAG(ma8_prcp,6) OVER w,1) AS prcp_ma_diff_lag6,
    ROUND(ma8_prcp - LAG(ma8_prcp,7) OVER w,1) AS prcp_ma_diff_lag7,
    ROUND(ma8_prcp - LAG(ma8_prcp,8) OVER w,1) AS prcp_ma_diff_lag8,

    -- wind-speed MA differences
    ROUND(ma8_wind - LAG(ma8_wind,1) OVER w,1) AS wind_ma_diff_lag1,
    ROUND(ma8_wind - LAG(ma8_wind,2) OVER w,1) AS wind_ma_diff_lag2,
    ROUND(ma8_wind - LAG(ma8_wind,3) OVER w,1) AS wind_ma_diff_lag3,
    ROUND(ma8_wind - LAG(ma8_wind,4) OVER w,1) AS wind_ma_diff_lag4,
    ROUND(ma8_wind - LAG(ma8_wind,5) OVER w,1) AS wind_ma_diff_lag5,
    ROUND(ma8_wind - LAG(ma8_wind,6) OVER w,1) AS wind_ma_diff_lag6,
    ROUND(ma8_wind - LAG(ma8_wind,7) OVER w,1) AS wind_ma_diff_lag7,
    ROUND(ma8_wind - LAG(ma8_wind,8) OVER w,1) AS wind_ma_diff_lag8
  FROM ma8
  WINDOW w AS (ORDER BY obs_date)
)
SELECT *
FROM final
WHERE obs_date >= '2019-01-09'      -- first date with a complete 8-day window
ORDER BY obs_date;