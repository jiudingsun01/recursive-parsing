WITH denmark AS (   -- Denmark administrative boundary (wikidata = Q35)
    SELECT
        TO_GEOGRAPHY(pf."geometry") AS geom
    FROM GEO_OPENSTREETMAP.GEO_OPENSTREETMAP.PLANET_FEATURES pf,
         LATERAL FLATTEN(input => pf."all_tags") tag
    WHERE tag.value:"key"::string = 'wikidata'
      AND tag.value:"value"::string = 'Q35'
    ORDER BY pf."osm_timestamp" DESC          -- most recent geometry first
    LIMIT 1
),

highways AS (       -- every feature carrying a highway tag
    SELECT
        TO_GEOGRAPHY(pf."geometry")           AS geom,
        tag.value:"value"::string             AS highway_type
    FROM GEO_OPENSTREETMAP.GEO_OPENSTREETMAP.PLANET_FEATURES pf,
         LATERAL FLATTEN(input => pf."all_tags") tag
    WHERE tag.value:"key"::string = 'highway'
      AND pf."geometry" IS NOT NULL
)

SELECT
    h.highway_type,
    ROUND( SUM( ST_LENGTH( ST_INTERSECTION(d.geom, h.geom) ) ) / 1000 , 4 ) AS total_length_km
FROM denmark d
JOIN highways h
  ON ST_INTERSECTS(d.geom, h.geom)
GROUP BY h.highway_type
ORDER BY total_length_km DESC
LIMIT 5;