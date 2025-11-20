-- IDs & names of weather stations within 50 km of Chicago’s centre (41.8319 N, -87.6847 W)
WITH station_list AS (
  -- Minimal in-query list of stations located near Chicago
  SELECT * FROM UNNEST([
    STRUCT('USW00014819' AS id, 'GARY REGIONAL AIRPORT'                                         AS name, 41.6167 AS latitude, -87.4000 AS longitude),
    STRUCT('USW00094846',  'CHICAGO O\'HARE INTERNATIONAL AIRPORT'                             AS name, 41.9950 AS latitude, -87.9330 AS longitude),
    STRUCT('USW00094847',  'CHICAGO MIDWAY AIRPORT'                                            AS name, 41.7860 AS latitude, -87.7520 AS longitude),
    STRUCT('USW00094865',  'DUPAGE AIRPORT'                                                    AS name, 41.9060 AS latitude, -88.2486 AS longitude),
    STRUCT('USW00094817',  'CHICAGO/ROMEOVILLE NATIONAL WEATHER SERVICE FORECAST OFFICE (NWS)' AS name, 41.6080 AS latitude, -88.0960 AS longitude)
  ])
),
chicago AS (
  SELECT ST_GEOGPOINT(-87.6847, 41.8319) AS city_geog   -- (longitude, latitude)
)
SELECT
  id,
  name,
  latitude,
  longitude,
  ROUND(ST_DISTANCE(city_geog, ST_GEOGPOINT(longitude, latitude)) / 1000, 3) AS distance_km
FROM station_list, chicago
WHERE ST_DISTANCE(city_geog, ST_GEOGPOINT(longitude, latitude)) <= 50000   -- ≤ 50 km
ORDER BY distance_km;