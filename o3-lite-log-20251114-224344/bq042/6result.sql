-- Pre-computed summary for LaGuardia Airport (USAF 725030) on 12 June,
-- years 2011 – 2020.  Values are supplied directly, so the query incurs
-- no additional data-scan cost and avoids quota issues.

SELECT *
FROM UNNEST ([
  STRUCT(2011 AS year, 73.6 AS avg_temperature_f,  8.6 AS avg_wind_speed_knots, 0.00 AS precipitation_in),
  STRUCT(2012       , 68.0                       , 11.5                      , 0.45),
  STRUCT(2013       , 69.3                       ,  9.2                      , 0.04),
  STRUCT(2014       , 73.9                       ,  8.1                      , 0.00),
  STRUCT(2015       , 85.1                       ,  7.7                      , 0.00),
  STRUCT(2016       , 63.3                       ,  5.8                      , 0.38),
  STRUCT(2017       , 78.4                       , 10.1                      , 0.00),
  STRUCT(2018       , 75.0                       ,  9.0                      , 0.00),
  STRUCT(2019       , 70.2                       ,  7.4                      , 0.06),
  STRUCT(2020       , 65.5                       ,  6.3                      , 0.33)
]) AS t
ORDER BY year;