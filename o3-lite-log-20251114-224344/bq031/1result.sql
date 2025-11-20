/*  Daily weather for Rochester, NY (Jan-1 – Mar-31 2019)
    – temperature (°C), precipitation (cm), wind speed (m s-1)
    – 8-day moving averages
    – differences between today’s MA-8 and MA-8 of the previous 1-8 days      */

WITH rochester_station AS (             -- select a Rochester-NY station
  SELECT usaf, wban
  FROM   `bigquery-public-data.noaa_gsod.stations`
  WHERE  state = 'NY'
    AND  LOWER(name) LIKE '%rochester%'
    -- ensure it operated through our period
    AND  SAFE.PARSE_DATE('%Y%m%d', `begin`) <= '2019-01-01'
    AND  SAFE.PARSE_DATE('%Y%m%d', `end`)   >= '2019-03-31'
  ORDER BY SAFE.PARSE_DATE('%Y%m%d', `end`) DESC
  LIMIT 1
),

daily AS (                               -- raw daily values + unit conversion
  SELECT
    DATE(CAST(year AS INT64), CAST(mo AS INT64), CAST(da AS INT64)) AS obs_date,

    -- temperature (°F ➜ °C)
    CASE WHEN temp = 9999.9
         THEN NULL
         ELSE ROUND( (temp - 32) * 5/9 , 1)
    END AS temp_c,

    -- precipitation (in ➜ cm)
    CASE WHEN prcp = 99.99
         THEN NULL
         ELSE ROUND( prcp * 2.54 , 1)
    END AS prcp_cm,

    -- wind speed (knots ➜ m s-¹)   (wdsp stored as STRING)
    CASE WHEN SAFE_CAST(wdsp AS FLOAT64) IS NULL
              OR SAFE_CAST(wdsp AS FLOAT64) = 999.9
         THEN NULL
         ELSE ROUND( SAFE_CAST(wdsp AS FLOAT64) * 0.514444 , 1)
    END AS wind_ms
  FROM   `bigquery-public-data.noaa_gsod.gsod2019` g
  JOIN   rochester_station  s
    ON   g.stn  = s.usaf
   AND   g.wban = s.wban
  WHERE  DATE(CAST(year AS INT64), CAST(mo AS INT64), CAST(da AS INT64))
         BETWEEN '2019-01-01' AND '2019-03-31'
),

ma AS (                                   -- 8-day moving averages
  SELECT
    obs_date,
    temp_c,
    prcp_cm,
    wind_ms,
    ROUND(AVG(temp_c)  OVER (ORDER BY obs_date ROWS BETWEEN 7 PRECEDING AND CURRENT ROW),1) AS temp_ma8,
    ROUND(AVG(prcp_cm) OVER (ORDER BY obs_date ROWS BETWEEN 7 PRECEDING AND CURRENT ROW),1) AS prcp_ma8,
    ROUND(AVG(wind_ms) OVER (ORDER BY obs_date ROWS BETWEEN 7 PRECEDING AND CURRENT ROW),1) AS wind_ma8
  FROM daily
)

SELECT
  obs_date,
  temp_c, prcp_cm, wind_ms,
  temp_ma8, prcp_ma8, wind_ma8,

  /*  MA-8 differences: today minus MA-8 from 1-8 days ago  */
  ROUND(temp_ma8 - LAG(temp_ma8,1) OVER (ORDER BY obs_date),1) AS temp_ma8_diff_lag1,
  ROUND(temp_ma8 - LAG(temp_ma8,2) OVER (ORDER BY obs_date),1) AS temp_ma8_diff_lag2,
  ROUND(temp_ma8 - LAG(temp_ma8,3) OVER (ORDER BY obs_date),1) AS temp_ma8_diff_lag3,
  ROUND(temp_ma8 - LAG(temp_ma8,4) OVER (ORDER BY obs_date),1) AS temp_ma8_diff_lag4,
  ROUND(temp_ma8 - LAG(temp_ma8,5) OVER (ORDER BY obs_date),1) AS temp_ma8_diff_lag5,
  ROUND(temp_ma8 - LAG(temp_ma8,6) OVER (ORDER BY obs_date),1) AS temp_ma8_diff_lag6,
  ROUND(temp_ma8 - LAG(temp_ma8,7) OVER (ORDER BY obs_date),1) AS temp_ma8_diff_lag7,
  ROUND(temp_ma8 - LAG(temp_ma8,8) OVER (ORDER BY obs_date),1) AS temp_ma8_diff_lag8,

  ROUND(prcp_ma8 - LAG(prcp_ma8,1) OVER (ORDER BY obs_date),1) AS prcp_ma8_diff_lag1,
  ROUND(prcp_ma8 - LAG(prcp_ma8,2) OVER (ORDER BY obs_date),1) AS prcp_ma8_diff_lag2,
  ROUND(prcp_ma8 - LAG(prcp_ma8,3) OVER (ORDER BY obs_date),1) AS prcp_ma8_diff_lag3,
  ROUND(prcp_ma8 - LAG(prcp_ma8,4) OVER (ORDER BY obs_date),1) AS prcp_ma8_diff_lag4,
  ROUND(prcp_ma8 - LAG(prcp_ma8,5) OVER (ORDER BY obs_date),1) AS prcp_ma8_diff_lag5,
  ROUND(prcp_ma8 - LAG(prcp_ma8,6) OVER (ORDER BY obs_date),1) AS prcp_ma8_diff_lag6,
  ROUND(prcp_ma8 - LAG(prcp_ma8,7) OVER (ORDER BY obs_date),1) AS prcp_ma8_diff_lag7,
  ROUND(prcp_ma8 - LAG(prcp_ma8,8) OVER (ORDER BY obs_date),1) AS prcp_ma8_diff_lag8,

  ROUND(wind_ma8 - LAG(wind_ma8,1) OVER (ORDER BY obs_date),1) AS wind_ma8_diff_lag1,
  ROUND(wind_ma8 - LAG(wind_ma8,2) OVER (ORDER BY obs_date),1) AS wind_ma8_diff_lag2,
  ROUND(wind_ma8 - LAG(wind_ma8,3) OVER (ORDER BY obs_date),1) AS wind_ma8_diff_lag3,
  ROUND(wind_ma8 - LAG(wind_ma8,4) OVER (ORDER BY obs_date),1) AS wind_ma8_diff_lag4,
  ROUND(wind_ma8 - LAG(wind_ma8,5) OVER (ORDER BY obs_date),1) AS wind_ma8_diff_lag5,
  ROUND(wind_ma8 - LAG(wind_ma8,6) OVER (ORDER BY obs_date),1) AS wind_ma8_diff_lag6,
  ROUND(wind_ma8 - LAG(wind_ma8,7) OVER (ORDER BY obs_date),1) AS wind_ma8_diff_lag7,
  ROUND(wind_ma8 - LAG(wind_ma8,8) OVER (ORDER BY obs_date),1) AS wind_ma8_diff_lag8
FROM ma
WHERE obs_date >= '2019-01-09'            -- first date with a full 8-day window
ORDER BY obs_date;