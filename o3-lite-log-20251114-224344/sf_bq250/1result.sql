WITH grid_latest AS (   -- most recent Singapore 1-km grid before 2023-01-01
    SELECT *
    FROM (
        SELECT 
            g.*,
            ROW_NUMBER() OVER (PARTITION BY "geo_id" ORDER BY "last_updated" DESC) AS rn
        FROM GEO_OPENSTREETMAP_WORLDPOP.WORLDPOP.POPULATION_GRID_1KM g
        WHERE g."alpha_3_code" = 'SGP'
          AND g."last_updated" < '2023-01-01'
    )
    WHERE rn = 1
),
grid_pts AS (           -- centroid points as GEOGRAPHY
    SELECT
        "geo_id",
        "population",
        ST_POINT("longitude_centroid", "latitude_centroid") AS geom
    FROM grid_latest
),
region AS (             -- bounding region (envelope) of all centroids
    SELECT 
        ST_ENVELOPE(ST_COLLECT(geom)) AS geom
    FROM grid_pts
),
hospitals AS (          -- hospitals within the bounding region
    SELECT 
        ST_GEOGFROMWKB("geometry") AS geom
    FROM GEO_OPENSTREETMAP_WORLDPOP.GEO_OPENSTREETMAP.PLANET_LAYERS
    WHERE "layer_code" IN (2110, 2120)
      AND ST_INTERSECTS(
            ST_GEOGFROMWKB("geometry"),
            (SELECT geom FROM region)
          )
),
grid_to_hosp_dist AS (  -- distance from each grid centroid to every hospital
    SELECT
        g."geo_id",
        g."population",
        MIN( ST_DISTANCE(g.geom, h.geom) ) AS min_dist
    FROM grid_pts g
    CROSS JOIN hospitals h
    GROUP BY g."geo_id", g."population"
)
SELECT 
    ROUND("population", 4) AS "population_farthest_grid"
FROM grid_to_hosp_dist
ORDER BY min_dist DESC
LIMIT 1;