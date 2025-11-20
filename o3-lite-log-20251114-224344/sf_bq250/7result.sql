WITH
/* --------------------------------------------------------------
1.  Latest (before 2023-01-01) 1-km population-grid cells for Singapore
-------------------------------------------------------------- */
sg_grid AS (
    SELECT
        "geo_id",
        "population",
        ST_POINT("longitude_centroid", "latitude_centroid") AS geom          -- centroid as GEOGRAPHY
    FROM GEO_OPENSTREETMAP_WORLDPOP.WORLDPOP.POPULATION_GRID_1KM
    WHERE "alpha_3_code" = 'SGP'
      AND "last_updated" = (
              SELECT MAX("last_updated")
              FROM GEO_OPENSTREETMAP_WORLDPOP.WORLDPOP.POPULATION_GRID_1KM
              WHERE "alpha_3_code" = 'SGP'
                AND "last_updated" < DATE '2023-01-01'
          )
),

/* --------------------------------------------------------------
2.  Bounding polygon (envelope of collected centroids)
-------------------------------------------------------------- */
hull AS (
    SELECT
        ST_ENVELOPE(
            ST_COLLECT(geom)
        ) AS hull_geom
    FROM sg_grid
),

/* --------------------------------------------------------------
3.  Hospitals (layer_code 2110 or 2120) inside the bounding polygon
-------------------------------------------------------------- */
hospitals AS (
    SELECT
        ST_GEOGFROMWKB("geometry") AS hosp_geom
    FROM GEO_OPENSTREETMAP_WORLDPOP.GEO_OPENSTREETMAP.PLANET_LAYERS pl
        JOIN hull ON TRUE
    WHERE pl."layer_code" IN (2110, 2120)
      AND ST_INTERSECTS(
              ST_GEOGFROMWKB(pl."geometry"),
              hull.hull_geom
          )
),

/* --------------------------------------------------------------
4.  Distance from each grid cell to its nearest hospital
-------------------------------------------------------------- */
grid_distances AS (
    SELECT
        g."geo_id",
        g."population",
        MIN(ST_DISTANCE(g.geom, h.hosp_geom)) AS nearest_hosp_dist
    FROM sg_grid g
    CROSS JOIN hospitals h
    GROUP BY g."geo_id", g."population"
),

/* --------------------------------------------------------------
5.  Identify the maximum of the nearest-hospital distances
-------------------------------------------------------------- */
max_dist AS (
    SELECT MAX(nearest_hosp_dist) AS max_near_dist
    FROM grid_distances
)

/* --------------------------------------------------------------
6.  Sum population of grid cell(s) with the maximum distance
-------------------------------------------------------------- */
SELECT
    ROUND(SUM(gd."population"), 4) AS "TOTAL_POPULATION_FARTHEST_GRID"
FROM grid_distances gd
JOIN max_dist md
  ON gd.nearest_hosp_dist = md.max_near_dist;