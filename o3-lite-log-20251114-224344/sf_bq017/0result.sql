WITH denmark_boundary AS (   -- Denmark multipolygon (wikidata = Q35)
    SELECT
        TO_GEOGRAPHY("geometry") AS geom
    FROM GEO_OPENSTREETMAP.GEO_OPENSTREETMAP.PLANET_RELATIONS pr,
         LATERAL FLATTEN(INPUT => pr."all_tags") tag
    WHERE tag.value:"key"::string  = 'wikidata'
      AND tag.value:"value"::string = 'Q35'
    ORDER BY pr."version" DESC
    LIMIT 1
),
bbox AS (                     -- rectangular envelope of Denmark
    SELECT ST_ENVELOPE(geom) AS g FROM denmark_boundary
),
highway_features AS (         -- features with highway=* tag roughly inside Denmark
    SELECT
        tag.value:"value"::string        AS highway_type,
        TO_GEOGRAPHY(pf."geometry")      AS geom
    FROM GEO_OPENSTREETMAP.GEO_OPENSTREETMAP.PLANET_FEATURES pf,
         LATERAL FLATTEN(INPUT => pf."all_tags") tag,
         bbox
    WHERE tag.value:"key"::string = 'highway'
      AND pf."geometry" IS NOT NULL
      AND ST_INTERSECTS(TO_GEOGRAPHY(pf."geometry"), g)   -- coarse filter via envelope
)
SELECT
    highway_type,
    ROUND(
        SUM(
            ST_LENGTH(
                ST_INTERSECTION(h.geom, d.geom)           -- trim to Denmark boundary
            )
        ),
        4
    ) AS total_length_m
FROM highway_features h
CROSS JOIN denmark_boundary d
WHERE ST_INTERSECTS(h.geom, d.geom)                       -- precise spatial filter
GROUP BY highway_type
ORDER BY total_length_m DESC
LIMIT 5;