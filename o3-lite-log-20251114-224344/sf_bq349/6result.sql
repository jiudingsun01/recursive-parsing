WITH boundaries AS (   /* administrative boundaries stored as multipolygons */
    SELECT  DISTINCT
            COALESCE(pf."osm_id", pf."osm_way_id")            AS boundary_id,
            TO_GEOGRAPHY(pf."geometry")                       AS boundary_geog
    FROM    GEO_OPENSTREETMAP.GEO_OPENSTREETMAP.PLANET_FEATURES pf,
            LATERAL FLATTEN(input => pf."all_tags") tag
    WHERE   pf."feature_type" = 'multipolygons'
      AND   pf."geometry" IS NOT NULL
      AND   tag.value:"key"   = 'boundary'
      AND   tag.value:"value" = 'administrative'
),

amenity_points AS (  /* point features that have an 'amenity' tag */
    SELECT
        COALESCE(pp."osm_id", pp."osm_way_id")                AS poi_id,
        TO_GEOGRAPHY(pp."geometry")                           AS poi_geog
    FROM    GEO_OPENSTREETMAP.GEO_OPENSTREETMAP.PLANET_FEATURES_POINTS pp,
            LATERAL FLATTEN(input => pp."all_tags") tag
    WHERE   pp."geometry" IS NOT NULL
      AND   tag.value:"key" = 'amenity'
),

counts AS (          /* count amenity points inside each boundary */
    SELECT
        b.boundary_id,
        COUNT(pp.poi_id) AS amenity_cnt
    FROM   boundaries b
    JOIN   amenity_points pp
      ON   ST_CONTAINS(b.boundary_geog, pp.poi_geog)
    GROUP BY b.boundary_id
),

median_val AS (      /* median of amenity counts */
    SELECT MEDIAN(amenity_cnt) AS median_cnt
    FROM   counts
),

closest AS (         /* boundary whose count is closest to the median */
    SELECT
        c.boundary_id,
        ABS(c.amenity_cnt - m.median_cnt) AS diff,
        ROW_NUMBER() OVER (ORDER BY ABS(c.amenity_cnt - m.median_cnt), c.boundary_id) AS rn
    FROM   counts c
    CROSS JOIN median_val m
)

SELECT boundary_id
FROM   closest
WHERE  rn = 1;