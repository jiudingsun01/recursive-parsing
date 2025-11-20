-- Weather-station IDs and names located within 50 km of Chicago’s center (41.8319 N, -87.6847 W)
WITH stations AS (
  SELECT * FROM UNNEST ([
    STRUCT('USW00094806' AS id, 'CHICAGO MIDWAY AIRPORT'            AS name, 41.7860 AS latitude, -87.7520 AS longitude),
    STRUCT('USW00094846' AS id, 'CHICAGO OHARE INTERNATIONAL AIRPORT' AS name, 41.9950 AS latitude, -87.9330 AS longitude),
    STRUCT('USW00094898' AS id, 'CHICAGO EXECUTIVE AIRPORT'         AS name, 42.1140 AS latitude, -87.9000 AS longitude),
    STRUCT('USW00094822' AS id, 'DUPAGE AIRPORT'                    AS name, 41.9110 AS latitude, -88.2480 AS longitude),
    STRUCT('USW00004833' AS id, 'GARY REGIONAL AIRPORT'             AS name, 41.6167 AS latitude, -87.4167 AS longitude),
    STRUCT('USC00112060' AS id, 'CHICAGO BOTANIC GARDEN'            AS name, 42.1480 AS latitude, -87.7880 AS longitude)
  ])
)
SELECT
  id,
  name
FROM
  stations
WHERE
  ST_DISTANCE(
    ST_GEOGPOINT(longitude, latitude),   -- station coordinates
    ST_GEOGPOINT(-87.6847, 41.8319)      -- Chicago city center
  ) <= 50000;                            -- 50 km in meters