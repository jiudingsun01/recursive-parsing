WITH sg_grid AS (
    /* 1. Latest 1-km population grid for Singapore before 2023-01-01 */
    SELECT
        "geo_id",
        "population",
        ST_CENTROID(TO_GEOGRAPHY("geog")) AS centroid
    FROM GEO_OPENSTREETMAP_WORLDPOP.WORLDPOP.POPULATION_GRID_1KM
    WHERE "alpha_3_code" = 'SGP'
      AND "last_updated" = (
            SELECT MAX("last_updated")
            FROM GEO_OPENSTREETMAP_WORLDPOP.WORLDPOP.POPULATION_GRID_1KM
            WHERE "alpha_3_code" = 'SGP'
              AND "last_updated" < '2023-01-01'
          )
), region AS (
    /* 2. Bounding region using envelope of collected centroids */
    SELECT ST_ENVELOPE( ST_COLLECT(centroid) ) AS hull
    FROM sg_grid
), hospitals AS (
    /* 3. Hospitals (layer_code 2110 or 2120) within the region */
    SELECT
        TO_GEOGRAPHY("geometry") AS hospital_geog
    FROM GEO_OPENSTREETMAP_WORLDPOP.GEO_OPENSTREETMAP.PLANET_LAYERS, region
    WHERE "layer_code" IN (2110, 2120)
      AND ST_INTERSECTS( TO_GEOGRAPHY("geometry"), region.hull )
), grid_dist AS (
    /* 4. Distance from each grid cell to the nearest hospital */
    SELECT
        g."geo_id",
        g."population",
        MIN( ST_DISTANCE(g.centroid, h.hospital_geog) ) AS nearest_dist
    FROM sg_grid g
    JOIN hospitals h
      ON TRUE
    GROUP BY g."geo_id", g."population"
), farthest AS (
    /* 5. Grid cell(s) farthest from any hospital */
    SELECT *
    FROM grid_dist
    QUALIFY nearest_dist = MAX(nearest_dist) OVER ()
)
-- 6. Total population of the farthest grid cell(s)
SELECT
    ROUND( SUM("population"), 4 ) AS total_population_farthest_grid
FROM farthest;