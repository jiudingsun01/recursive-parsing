WITH sg_grids AS (   /* 1. 1-km population-grid rows for Singapore before 2023-01-01 */
    SELECT
        "geo_id",
        "population",
        ST_MAKEPOINT("longitude_centroid","latitude_centroid")                AS geo_pt,
        ROW_NUMBER() OVER (PARTITION BY "geo_id"
                           ORDER BY "last_updated" DESC)                      AS rn
    FROM GEO_OPENSTREETMAP_WORLDPOP.WORLDPOP.POPULATION_GRID_1KM
    WHERE "alpha_3_code" = 'SGP'
      AND "last_updated" < '2023-01-01'
), sg_latest AS (      /* 2. keep the most-recent record for every grid cell            */
    SELECT "geo_id",
           "population",
           geo_pt
    FROM sg_grids
    WHERE rn = 1
), sg_hull AS (        /* 3. bounding region via convex hull (approximated here with ST_ENVELOPE of all centroids) */
    SELECT ST_ENVELOPE( ST_COLLECT(geo_pt) ) AS hull_geo
    FROM sg_latest
), hospitals_raw AS (  /* 4. all hospital-type objects from planet layers               */
    SELECT
        "osm_id",
        ST_CENTROID( TO_GEOGRAPHY("geometry") ) AS hosp_geo
    FROM GEO_OPENSTREETMAP_WORLDPOP.GEO_OPENSTREETMAP.PLANET_LAYERS
    WHERE "layer_code" IN (2110, 2120)   /* 2110 = hospital, 2120 = doctors */
), hosp_in_sg AS (     /* 5. hospitals that lie inside the Singapore bounding region    */
    SELECT hr.hosp_geo
    FROM hospitals_raw hr
    CROSS JOIN sg_hull sh
    WHERE ST_INTERSECTS(hr.hosp_geo, sh.hull_geo)
), grid_distances AS ( /* 6. distance from each grid cell to its nearest hospital       */
    SELECT
        g."geo_id",
        g."population",
        MIN( ST_DISTANCE(g.geo_pt , h.hosp_geo) ) AS nearest_dist_m
    FROM sg_latest g
    JOIN hosp_in_sg h
      ON TRUE                                   /* Cartesian join to compute distances */
    GROUP BY g."geo_id", g."population"
), farthest_grid AS (  /* 7. grid cell farthest from any hospital                       */
    SELECT *
    FROM grid_distances
    ORDER BY nearest_dist_m DESC
    LIMIT 1
)
SELECT ROUND("population", 4) AS "TOTAL_POPULATION_FARTHEST_GRID_CELL"
FROM farthest_grid;