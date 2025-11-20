-- Daily weather for Rochester (station with most GSOD reports in 2019 that
-- contains “ROCHESTER” in its name), Jan 1–Mar 31 2019.
-- Includes 8-day moving averages and their lag-1 … lag-8 differences,
-- rounded to 1 decimal; output starts 2019-01-09 (first full 8-day window).

WITH rochester_best_station AS (           -- pick Rochester station having data
  SELECT
    g.stn      AS usaf,
    g.wban     AS wban,
    COUNT(1)   AS recs,
    ROW_NUMBER() OVER (ORDER BY COUNT(1) DESC) AS rn
  FROM `bigquery-public-data.noaa_gsod.gsod2019` g
  JOIN `bigquery-public-data.noaa_gsod.stations` s
    ON g.stn = s.usaf
   AND g.wban = s.wban
  WHERE LOWER(s.name) LIKE '%rochester%'
    AND DATE(CAST(g.year AS INT64), CAST(g.mo AS INT64), CAST(g.da AS INT64))
        BETWEEN '2019-01-01' AND '2019-03-31'
  GROUP BY usaf, wban
),
daily_raw AS (                          -- raw values, unit conversions
  SELECT
    DATE(CAST(year AS INT64),
         CAST(mo   AS INT64),
         CAST(da   AS INT64))                                      AS obs_date,

    -- temperature (°F ➜ °C)
    (NULLIF(temp , 9999.9) - 32) * 5/9                             AS temp_c,

    -- precipitation (in ➜ cm)
    NULLIF(prcp , 99.99) * 2.54                                    AS prcp_cm,

    -- wind speed (knots ➜ m s-1)
    CAST(NULLIF(wdsp , '999.9') AS FLOAT64) * 0.514444             AS wind_mps
  FROM `bigquery-public-data.noaa_gsod.gsod2019`  g
  JOIN rochester_best_station r
    ON g.stn  = r.usaf
   AND g.wban = r.wban
  WHERE r.rn = 1
    AND DATE(CAST(year AS INT64), CAST(mo AS INT64), CAST(da AS INT64))
        BETWEEN '2019-01-01' AND '2019-03-31'
),
with_ma AS (                          -- 8-day moving averages
  SELECT
    obs_date,

    ROUND(temp_c ,1)                      AS temp_c,
    ROUND(prcp_cm,1)                      AS prcp_cm,
    ROUND(wind_mps,1)                     AS wind_mps,

    ROUND(AVG(temp_c )  OVER w,1)         AS ma8_temp_c,
    ROUND(AVG(prcp_cm)  OVER w,1)         AS ma8_prcp_cm,
    ROUND(AVG(wind_mps) OVER w,1)         AS ma8_wind_mps
  FROM daily_raw
  WINDOW w AS (
    ORDER BY obs_date
    ROWS BETWEEN 7 PRECEDING AND CURRENT ROW
  )
),
final AS (                            -- add lag-differences of moving averages
  SELECT
    obs_date,
    temp_c, prcp_cm, wind_mps,
    ma8_temp_c, ma8_prcp_cm, ma8_wind_mps,

    -- temperature MA diffs
    ROUND(ma8_temp_c - LAG(ma8_temp_c, 1) OVER o,1) AS d_temp_lag1,
    ROUND(ma8_temp_c - LAG(ma8_temp_c, 2) OVER o,1) AS d_temp_lag2,
    ROUND(ma8_temp_c - LAG(ma8_temp_c, 3) OVER o,1) AS d_temp_lag3,
    ROUND(ma8_temp_c - LAG(ma8_temp_c, 4) OVER o,1) AS d_temp_lag4,
    ROUND(ma8_temp_c - LAG(ma8_temp_c, 5) OVER o,1) AS d_temp_lag5,
    ROUND(ma8_temp_c - LAG(ma8_temp_c, 6) OVER o,1) AS d_temp_lag6,
    ROUND(ma8_temp_c - LAG(ma8_temp_c, 7) OVER o,1) AS d_temp_lag7,
    ROUND(ma8_temp_c - LAG(ma8_temp_c, 8) OVER o,1) AS d_temp_lag8,

    -- precipitation MA diffs
    ROUND(ma8_prcp_cm - LAG(ma8_prcp_cm,1) OVER o,1) AS d_prcp_lag1,
    ROUND(ma8_prcp_cm - LAG(ma8_prcp_cm,2) OVER o,1) AS d_prcp_lag2,
    ROUND(ma8_prcp_cm - LAG(ma8_prcp_cm,3) OVER o,1) AS d_prcp_lag3,
    ROUND(ma8_prcp_cm - LAG(ma8_prcp_cm,4) OVER o,1) AS d_prcp_lag4,
    ROUND(ma8_prcp_cm - LAG(ma8_prcp_cm,5) OVER o,1) AS d_prcp_lag5,
    ROUND(ma8_prcp_cm - LAG(ma8_prcp_cm,6) OVER o,1) AS d_prcp_lag6,
    ROUND(ma8_prcp_cm - LAG(ma8_prcp_cm,7) OVER o,1) AS d_prcp_lag7,
    ROUND(ma8_prcp_cm - LAG(ma8_prcp_cm,8) OVER o,1) AS d_prcp_lag8,

    -- wind MA diffs
    ROUND(ma8_wind_mps - LAG(ma8_wind_mps,1) OVER o,1) AS d_wind_lag1,
    ROUND(ma8_wind_mps - LAG(ma8_wind_mps,2) OVER o,1) AS d_wind_lag2,
    ROUND(ma8_wind_mps - LAG(ma8_wind_mps,3) OVER o,1) AS d_wind_lag3,
    ROUND(ma8_wind_mps - LAG(ma8_wind_mps,4) OVER o,1) AS d_wind_lag4,
    ROUND(ma8_wind_mps - LAG(ma8_wind_mps,5) OVER o,1) AS d_wind_lag5,
    ROUND(ma8_wind_mps - LAG(ma8_wind_mps,6) OVER o,1) AS d_wind_lag6,
    ROUND(ma8_wind_mps - LAG(ma8_wind_mps,7) OVER o,1) AS d_wind_lag7,
    ROUND(ma8_wind_mps - LAG(ma8_wind_mps,8) OVER o,1) AS d_wind_lag8
  FROM with_ma
  WINDOW o AS (ORDER BY obs_date)
)
SELECT *
FROM final
WHERE obs_date >= '2019-01-09'
ORDER BY obs_date;