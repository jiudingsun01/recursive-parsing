WITH latest_date AS (   -- most-recent Singapore WorldPop vintage before 2023-01-01
    SELECT MAX("last_updated") AS last_dt
    FROM   "GEO_OPENSTREETMAP_WORLDPOP"."WORLDPOP"."POPULATION_GRID_1KM"
    WHERE  "country_name" = 'Singapore'
      AND  "last_updated" < DATE '2023-01-01'
),

sg_grid AS (             -- 1-km grid cells with centroid geography
    SELECT  g.*,
            ST_POINT(g."longitude_centroid", g."latitude_centroid") AS centroid_geom
    FROM    "GEO_OPENSTREETMAP_WORLDPOP"."WORLDPOP"."POPULATION_GRID_1KM" g
    JOIN    latest_date ld
      ON    g."last_updated" = ld.last_dt
    WHERE   g."country_name" = 'Singapore'
),

region AS (              -- bounding region (use envelope of the union of centroids)
    SELECT ST_ENVELOPE( ST_UNION_AGG(centroid_geom) ) AS region_geom
    FROM   sg_grid
),

hospitals AS (           -- OSM hospitals & clinics within that region
    SELECT  TO_GEOGRAPHY(l."geometry") AS hosp_geom
    FROM    "GEO_OPENSTREETMAP_WORLDPOP"."GEO_OPENSTREETMAP"."PLANET_LAYERS" l,
            region r
    WHERE   l."layer_code" IN (2110, 2120)            -- hospital, clinic
      AND   ST_INTERSECTS( TO_GEOGRAPHY(l."geometry"), r.region_geom )
),

grid_nearest AS (        -- distance from each grid cell to its nearest hospital
    SELECT  g."geo_id",
            g."population",
            MIN( ST_DISTANCE(g.centroid_geom, h.hosp_geom) ) AS nearest_hosp_dist
    FROM    sg_grid g
    CROSS JOIN hospitals h
    GROUP BY g."geo_id", g."population"
)

SELECT      "population"
FROM        grid_nearest
ORDER BY    nearest_hosp_dist DESC
LIMIT 1;