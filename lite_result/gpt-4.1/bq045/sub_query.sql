WITH rainy_days_2023 AS (
  SELECT
    stn,
    wban,
    COUNTIF(prcp > 0 AND prcp != 99.99) AS rainy_days_2023
  FROM `bigquery-public-data.noaa_gsod.gsod2023`
  GROUP BY stn, wban
),
rainy_days_2022 AS (
  SELECT
    stn,
    wban,
    COUNTIF(prcp > 0 AND prcp != 99.99) AS rainy_days_2022
  FROM `bigquery-public-data.noaa_gsod.gsod2022`
  GROUP BY stn, wban
)
SELECT
  s.usaf,
  s.wban,
  s.name,
  s.country,
  s.state,
  s.call,
  s.lat,
  s.lon,
  s.elev,
  rd23.rainy_days_2023,
  COALESCE(rd22.rainy_days_2022, 0) AS rainy_days_2022
FROM `bigquery-public-data.noaa_gsod.stations` s
JOIN rainy_days_2023 rd23
  ON s.usaf = rd23.stn AND s.wban = rd23.wban
LEFT JOIN rainy_days_2022 rd22
  ON s.usaf = rd22.stn AND s.wban = rd22.wban
WHERE s.state = "WA"
  AND rd23.rainy_days_2023 > 150
ORDER BY rd23.rainy_days_2023 DESC