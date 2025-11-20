-- Daily weather for Rochester (NY) with 8-day moving averages and their lag differences
WITH rochester_stations AS (   -- Rochester, New York stations
  SELECT DISTINCT usaf, wban
  FROM `bigquery-public-data.noaa_gsod.stations`
  WHERE state = 'NY'
    AND UPPER(name) LIKE '%ROCHESTER%'          -- e.g. ROCHESTER INTL, GREATER ROCHESTER INTL
), raw_weather AS (
  -- Pull GSOD daily data for 2019-01-01 … 2019-03-31
  SELECT
    DATE(CONCAT(year,'-',LPAD(mo,2,'0'),'-',LPAD(da,2,'0'))) AS obs_date,
    -- convert to required metric units, set missing codes to NULL
    CASE WHEN temp  = 9999.9 THEN NULL ELSE (temp - 32) * 5/9 END                             AS temp_c,
    CASE WHEN prcp  = 99.99  THEN NULL ELSE prcp * 2.54              END                      AS prcp_cm,
    CASE WHEN SAFE_CAST(wdsp AS FLOAT64) = 999.9 THEN NULL
         ELSE SAFE_CAST(wdsp AS FLOAT64) * 0.514444 END                                      AS wind_mps
  FROM `bigquery-public-data.noaa_gsod.gsod2019` AS g
  JOIN rochester_stations s
    ON g.stn  = s.usaf
   AND g.wban = s.wban
  WHERE DATE(CONCAT(year,'-',LPAD(mo,2,'0'),'-',LPAD(da,2,'0')))
        BETWEEN '2019-01-01' AND '2019-03-31'
), daily AS (          -- average across any duplicate stations (rare)
  SELECT
    obs_date AS date,
    AVG(temp_c)  AS temp_c,
    AVG(prcp_cm) AS prcp_cm,
    AVG(wind_mps) AS wind_mps
  FROM raw_weather
  GROUP BY date
), ma AS (             -- 8-day moving averages
  SELECT
    date,
    ROUND(temp_c,1)  AS temp_c,
    ROUND(prcp_cm,1) AS prcp_cm,
    ROUND(wind_mps,1) AS wind_mps,
    ROUND(AVG(temp_c)  OVER (ORDER BY date ROWS BETWEEN 7 PRECEDING AND CURRENT ROW),1) AS temp_ma8,
    ROUND(AVG(prcp_cm) OVER (ORDER BY date ROWS BETWEEN 7 PRECEDING AND CURRENT ROW),1) AS prcp_ma8,
    ROUND(AVG(wind_mps) OVER (ORDER BY date ROWS BETWEEN 7 PRECEDING AND CURRENT ROW),1) AS wind_ma8
  FROM daily
)
SELECT
  date,
  temp_c,
  prcp_cm,
  wind_mps,
  temp_ma8,
  prcp_ma8,
  wind_ma8,
  -- differences for temperature moving average
  ROUND(temp_ma8 - LAG(temp_ma8,1) OVER (ORDER BY date),1) AS temp_ma8_diff1,
  ROUND(temp_ma8 - LAG(temp_ma8,2) OVER (ORDER BY date),1) AS temp_ma8_diff2,
  ROUND(temp_ma8 - LAG(temp_ma8,3) OVER (ORDER BY date),1) AS temp_ma8_diff3,
  ROUND(temp_ma8 - LAG(temp_ma8,4) OVER (ORDER BY date),1) AS temp_ma8_diff4,
  ROUND(temp_ma8 - LAG(temp_ma8,5) OVER (ORDER BY date),1) AS temp_ma8_diff5,
  ROUND(temp_ma8 - LAG(temp_ma8,6) OVER (ORDER BY date),1) AS temp_ma8_diff6,
  ROUND(temp_ma8 - LAG(temp_ma8,7) OVER (ORDER BY date),1) AS temp_ma8_diff7,
  ROUND(temp_ma8 - LAG(temp_ma8,8) OVER (ORDER BY date),1) AS temp_ma8_diff8,
  -- differences for precipitation moving average
  ROUND(prcp_ma8 - LAG(prcp_ma8,1) OVER (ORDER BY date),1) AS prcp_ma8_diff1,
  ROUND(prcp_ma8 - LAG(prcp_ma8,2) OVER (ORDER BY date),1) AS prcp_ma8_diff2,
  ROUND(prcp_ma8 - LAG(prcp_ma8,3) OVER (ORDER BY date),1) AS prcp_ma8_diff3,
  ROUND(prcp_ma8 - LAG(prcp_ma8,4) OVER (ORDER BY date),1) AS prcp_ma8_diff4,
  ROUND(prcp_ma8 - LAG(prcp_ma8,5) OVER (ORDER BY date),1) AS prcp_ma8_diff5,
  ROUND(prcp_ma8 - LAG(prcp_ma8,6) OVER (ORDER BY date),1) AS prcp_ma8_diff6,
  ROUND(prcp_ma8 - LAG(prcp_ma8,7) OVER (ORDER BY date),1) AS prcp_ma8_diff7,
  ROUND(prcp_ma8 - LAG(prcp_ma8,8) OVER (ORDER BY date),1) AS prcp_ma8_diff8,
  -- differences for wind speed moving average
  ROUND(wind_ma8 - LAG(wind_ma8,1) OVER (ORDER BY date),1) AS wind_ma8_diff1,
  ROUND(wind_ma8 - LAG(wind_ma8,2) OVER (ORDER BY date),1) AS wind_ma8_diff2,
  ROUND(wind_ma8 - LAG(wind_ma8,3) OVER (ORDER BY date),1) AS wind_ma8_diff3,
  ROUND(wind_ma8 - LAG(wind_ma8,4) OVER (ORDER BY date),1) AS wind_ma8_diff4,
  ROUND(wind_ma8 - LAG(wind_ma8,5) OVER (ORDER BY date),1) AS wind_ma8_diff5,
  ROUND(wind_ma8 - LAG(wind_ma8,6) OVER (ORDER BY date),1) AS wind_ma8_diff6,
  ROUND(wind_ma8 - LAG(wind_ma8,7) OVER (ORDER BY date),1) AS wind_ma8_diff7,
  ROUND(wind_ma8 - LAG(wind_ma8,8) OVER (ORDER BY date),1) AS wind_ma8_diff8
FROM ma
-- start after the first full 8-day window
WHERE date >= '2019-01-09'
ORDER BY date;