WITH amenity_nodes AS (
    SELECT
        hn."id",
        hn."username"
    FROM GEO_OPENSTREETMAP.GEO_OPENSTREETMAP."HISTORY_NODES" AS hn
         , LATERAL FLATTEN(INPUT => hn."all_tags") AS f
    WHERE 
          hn."version" = 1
      AND hn."latitude"  BETWEEN 31.1798246 AND 54.3798246
      AND hn."longitude" BETWEEN 18.4519921 AND 33.6519921
      AND LOWER(f.value:"key"::string)   = 'amenity'
      AND LOWER(f.value:"value"::string) IN ('hospital','clinic','doctors')
      AND NOT EXISTS (                       -- ensure node no longer exists in current dataset
            SELECT 1
            FROM GEO_OPENSTREETMAP.GEO_OPENSTREETMAP."PLANET_NODES" pn
            WHERE pn."id" = hn."id"
      )
)
SELECT 
    "username",
    COUNT(DISTINCT "id") AS "missing_amenity_nodes"
FROM amenity_nodes
GROUP BY "username"
ORDER BY "missing_amenity_nodes" DESC
LIMIT 3;