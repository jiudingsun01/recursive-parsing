WITH grid_cells AS (   /* 1-km Singapore population grid – latest data before 2023-01-01 */
    SELECT
        "geo_id",
        "population",
        ST_POINT("longitude_centroid", "latitude_centroid") AS geom
    FROM GEO_OPENSTREETMAP_WORLDPOP.WORLDPOP.POPULATION_GRID_1KM
    WHERE "alpha_3_code" = 'SGP'
      AND "last_updated" = (
            SELECT MAX("last_updated")
            FROM GEO_OPENSTREETMAP_WORLDPOP.WORLDPOP.POPULATION_GRID_1KM
            WHERE "alpha_3_code" = 'SGP'
              AND "last_updated" < '2023-01-01'
          )
),
/* Bounding region (rectangular envelope) for all grid-cell centroids */
boundary AS (
    SELECT ST_ENVELOPE(ST_UNION_AGG(geom)) AS geom
    FROM grid_cells
),
/* Hospitals (layer_code 2110 or 2120) inside the bounding region */
hospitals AS (
    SELECT
        ST_CENTROID(TO_GEOGRAPHY("geometry")) AS geom
    FROM GEO_OPENSTREETMAP_WORLDPOP.GEO_OPENSTREETMAP.PLANET_LAYERS hl
    JOIN boundary b
      ON ST_INTERSECTS(TO_GEOGRAPHY(hl."geometry"), b.geom)
    WHERE hl."layer_code" IN (2110, 2120)
),
/* Distance from each grid cell to its nearest hospital */
distances AS (
    SELECT
        gc."geo_id",
        gc."population",
        MIN(ST_DISTANCE(gc.geom, h.geom)) AS min_dist_m
    FROM grid_cells gc
    CROSS JOIN hospitals h
    GROUP BY gc."geo_id", gc."population"
)
/* Population of the grid cell farthest from any hospital */
SELECT
    "population"
FROM distances
QUALIFY ROW_NUMBER() OVER (ORDER BY min_dist_m DESC) = 1;