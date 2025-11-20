WITH latest_grid AS (      -- 1. most-recent (before 2023-01-01) 1-km population grid for Singapore
    SELECT
        "geo_id",
        "population",
        ST_POINT("longitude_centroid", "latitude_centroid") AS centroid_geom
    FROM  GEO_OPENSTREETMAP_WORLDPOP.WORLDPOP.POPULATION_GRID_1KM
    WHERE "alpha_3_code" = 'SGP'
      AND "last_updated" < '2023-01-01'
      QUALIFY "last_updated" = MAX("last_updated") OVER (PARTITION BY "geo_id")
),

hull AS (                   -- 2. bounding geometry (convex-hull substitute via envelope of union)
    SELECT ST_ENVELOPE(ST_UNION_AGG(centroid_geom)) AS hull_geom
    FROM   latest_grid
),

hospitals AS (              -- 3. hospitals / clinics within the bounding region
    SELECT DISTINCT
           TO_GEOGRAPHY("geometry") AS hosp_geom
    FROM   GEO_OPENSTREETMAP_WORLDPOP.GEO_OPENSTREETMAP.PLANET_LAYERS, hull
    WHERE  "layer_code" IN (2110, 2120)          -- 2110=hospital , 2120=doctors/clinic
      AND  ST_INTERSECTS(TO_GEOGRAPHY("geometry"), hull_geom)
),

grid_dist AS (              -- 4. distance from each grid cell to nearest hospital
    SELECT
        g."geo_id",
        g."population",
        MIN( ST_DISTANCE(g.centroid_geom, h.hosp_geom) ) AS min_dist_m
    FROM   latest_grid AS g
    JOIN   hospitals   AS h
          ON TRUE
    GROUP  BY g."geo_id", g."population"
),

farthest_cell AS (          -- 5. grid cell farthest from any hospital
    SELECT *
    FROM   grid_dist
    ORDER  BY min_dist_m DESC
    LIMIT  1
)

SELECT
    ROUND("population", 4) AS "population_of_farthest_grid_cell"
FROM   farthest_cell;