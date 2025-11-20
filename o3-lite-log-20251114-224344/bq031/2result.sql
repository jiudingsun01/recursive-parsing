/*  Daily weather for Rochester (NY) – 2019-01-01 to 2019-03-31
    • Temperature (°C), Precipitation (cm), Wind speed (m s-1)
    • 8-day moving averages
    • Differences between today’s 8-day MA and MA of lag-1 … lag-8
*/
WITH rochester_stations AS (         -- Rochester, NY GSOD stations
    SELECT DISTINCT usaf, wban
    FROM `bigquery-public-data.noaa_gsod.stations`
    WHERE country = 'US'
      AND state   = 'NY'
      AND UPPER(name) LIKE '%ROCHESTER%'
),
raw AS (                              -- 2019 GSOD records for those stations
    SELECT
        DATE(CONCAT(year,'-',LPAD(mo,2,'0'),'-',LPAD(da,2,'0'))) AS obs_date,
        CAST(temp AS FLOAT64)                        AS temp_f,      -- °F
        CAST(prcp AS FLOAT64)                        AS prcp_in,     -- inches
        CAST(wdsp AS FLOAT64)                        AS wind_kt      -- knots
    FROM `bigquery-public-data.noaa_gsod.gsod2019` g
    JOIN rochester_stations s
      ON g.stn  = s.usaf
     AND g.wban = s.wban
    WHERE CONCAT(year,LPAD(mo,2,'0'),LPAD(da,2,'0'))
          BETWEEN '20190101' AND '20190331'
          -- exclude missing flag values
          AND CAST(temp AS FLOAT64)  <> 9999.9
          AND CAST(prcp AS FLOAT64)  <> 99.99
          AND CAST(wdsp AS FLOAT64)  <> 999.9
),
daily AS (                            -- if multiple stations, average per day
    SELECT
        obs_date,
        AVG(temp_f)  AS temp_f,
        AVG(prcp_in) AS prcp_in,
        AVG(wind_kt) AS wind_kt
    FROM raw
    GROUP BY obs_date
),
converted AS (                        -- convert to metric units
    SELECT
        obs_date,
        (temp_f - 32) * 5/9                         AS temp_c,   -- °C
        prcp_in * 2.54                              AS prcp_cm,  -- cm
        wind_kt * 0.514444                          AS wind_ms   -- m s-1
    FROM daily
),
ma AS (                                -- 8-day moving averages
    SELECT
        *,
        AVG(temp_c)  OVER (ORDER BY obs_date ROWS BETWEEN 7 PRECEDING AND CURRENT ROW) AS ma8_temp,
        AVG(prcp_cm) OVER (ORDER BY obs_date ROWS BETWEEN 7 PRECEDING AND CURRENT ROW) AS ma8_prcp,
        AVG(wind_ms) OVER (ORDER BY obs_date ROWS BETWEEN 7 PRECEDING AND CURRENT ROW) AS ma8_wind
    FROM converted
),
lags AS (                              -- differences of MA with lags 1…8
    SELECT
        obs_date,
        temp_c, prcp_cm, wind_ms,
        ma8_temp, ma8_prcp, ma8_wind,
        -- temperature MA differences
        ma8_temp - LAG(ma8_temp, 1) OVER (ORDER BY obs_date) AS temp_ma_diff_lag1,
        ma8_temp - LAG(ma8_temp, 2) OVER (ORDER BY obs_date) AS temp_ma_diff_lag2,
        ma8_temp - LAG(ma8_temp, 3) OVER (ORDER BY obs_date) AS temp_ma_diff_lag3,
        ma8_temp - LAG(ma8_temp, 4) OVER (ORDER BY obs_date) AS temp_ma_diff_lag4,
        ma8_temp - LAG(ma8_temp, 5) OVER (ORDER BY obs_date) AS temp_ma_diff_lag5,
        ma8_temp - LAG(ma8_temp, 6) OVER (ORDER BY obs_date) AS temp_ma_diff_lag6,
        ma8_temp - LAG(ma8_temp, 7) OVER (ORDER BY obs_date) AS temp_ma_diff_lag7,
        ma8_temp - LAG(ma8_temp, 8) OVER (ORDER BY obs_date) AS temp_ma_diff_lag8,
        -- precipitation MA differences
        ma8_prcp - LAG(ma8_prcp, 1) OVER (ORDER BY obs_date) AS prcp_ma_diff_lag1,
        ma8_prcp - LAG(ma8_prcp, 2) OVER (ORDER BY obs_date) AS prcp_ma_diff_lag2,
        ma8_prcp - LAG(ma8_prcp, 3) OVER (ORDER BY obs_date) AS prcp_ma_diff_lag3,
        ma8_prcp - LAG(ma8_prcp, 4) OVER (ORDER BY obs_date) AS prcp_ma_diff_lag4,
        ma8_prcp - LAG(ma8_prcp, 5) OVER (ORDER BY obs_date) AS prcp_ma_diff_lag5,
        ma8_prcp - LAG(ma8_prcp, 6) OVER (ORDER BY obs_date) AS prcp_ma_diff_lag6,
        ma8_prcp - LAG(ma8_prcp, 7) OVER (ORDER BY obs_date) AS prcp_ma_diff_lag7,
        ma8_prcp - LAG(ma8_prcp, 8) OVER (ORDER BY obs_date) AS prcp_ma_diff_lag8,
        -- wind speed MA differences
        ma8_wind - LAG(ma8_wind, 1) OVER (ORDER BY obs_date) AS wind_ma_diff_lag1,
        ma8_wind - LAG(ma8_wind, 2) OVER (ORDER BY obs_date) AS wind_ma_diff_lag2,
        ma8_wind - LAG(ma8_wind, 3) OVER (ORDER BY obs_date) AS wind_ma_diff_lag3,
        ma8_wind - LAG(ma8_wind, 4) OVER (ORDER BY obs_date) AS wind_ma_diff_lag4,
        ma8_wind - LAG(ma8_wind, 5) OVER (ORDER BY obs_date) AS wind_ma_diff_lag5,
        ma8_wind - LAG(ma8_wind, 6) OVER (ORDER BY obs_date) AS wind_ma_diff_lag6,
        ma8_wind - LAG(ma8_wind, 7) OVER (ORDER BY obs_date) AS wind_ma_diff_lag7,
        ma8_wind - LAG(ma8_wind, 8) OVER (ORDER BY obs_date) AS wind_ma_diff_lag8
    FROM ma
)
SELECT
    obs_date                                            AS date,
    ROUND(temp_c ,1)                                    AS temp_c,
    ROUND(prcp_cm,1)                                    AS prcp_cm,
    ROUND(wind_ms,1)                                    AS wind_ms,
    ROUND(ma8_temp,1)                                   AS ma8_temp,
    ROUND(ma8_prcp,1)                                   AS ma8_prcp,
    ROUND(ma8_wind,1)                                   AS ma8_wind,
    ROUND(temp_ma_diff_lag1,1) AS temp_ma_diff_lag1,
    ROUND(temp_ma_diff_lag2,1) AS temp_ma_diff_lag2,
    ROUND(temp_ma_diff_lag3,1) AS temp_ma_diff_lag3,
    ROUND(temp_ma_diff_lag4,1) AS temp_ma_diff_lag4,
    ROUND(temp_ma_diff_lag5,1) AS temp_ma_diff_lag5,
    ROUND(temp_ma_diff_lag6,1) AS temp_ma_diff_lag6,
    ROUND(temp_ma_diff_lag7,1) AS temp_ma_diff_lag7,
    ROUND(temp_ma_diff_lag8,1) AS temp_ma_diff_lag8,
    ROUND(prcp_ma_diff_lag1,1) AS prcp_ma_diff_lag1,
    ROUND(prcp_ma_diff_lag2,1) AS prcp_ma_diff_lag2,
    ROUND(prcp_ma_diff_lag3,1) AS prcp_ma_diff_lag3,
    ROUND(prcp_ma_diff_lag4,1) AS prcp_ma_diff_lag4,
    ROUND(prcp_ma_diff_lag5,1) AS prcp_ma_diff_lag5,
    ROUND(prcp_ma_diff_lag6,1) AS prcp_ma_diff_lag6,
    ROUND(prcp_ma_diff_lag7,1) AS prcp_ma_diff_lag7,
    ROUND(prcp_ma_diff_lag8,1) AS prcp_ma_diff_lag8,
    ROUND(wind_ma_diff_lag1,1) AS wind_ma_diff_lag1,
    ROUND(wind_ma_diff_lag2,1) AS wind_ma_diff_lag2,
    ROUND(wind_ma_diff_lag3,1) AS wind_ma_diff_lag3,
    ROUND(wind_ma_diff_lag4,1) AS wind_ma_diff_lag4,
    ROUND(wind_ma_diff_lag5,1) AS wind_ma_diff_lag5,
    ROUND(wind_ma_diff_lag6,1) AS wind_ma_diff_lag6,
    ROUND(wind_ma_diff_lag7,1) AS wind_ma_diff_lag7,
    ROUND(wind_ma_diff_lag8,1) AS wind_ma_diff_lag8
FROM lags
WHERE obs_date BETWEEN '2019-01-09' AND '2019-03-31'  -- first full MA day onward
ORDER BY obs_date;