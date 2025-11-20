SELECT 
    q."username",
    COUNT(DISTINCT q."id") AS "number_of_historical_nodes"
FROM (
    SELECT 
        H."id",
        H."username"
    FROM GEO_OPENSTREETMAP.GEO_OPENSTREETMAP.HISTORY_NODES AS H
    LEFT JOIN GEO_OPENSTREETMAP.GEO_OPENSTREETMAP.PLANET_NODES AS P
           ON H."id" = P."id"                    -- keep only nodes no longer present
    CROSS JOIN LATERAL FLATTEN(INPUT => H."all_tags") AS tag    -- examine individual tags
    WHERE P."id" IS NULL
      AND TO_DOUBLE(H."latitude")  BETWEEN 31.1798246 AND 54.3798246
      AND TO_DOUBLE(H."longitude") BETWEEN 18.4519921 AND 33.6519921
      AND tag.value:"key"::string = 'amenity'
      AND LOWER(tag.value:"value"::string) IN ('hospital', 'clinic', 'doctors')
) AS q
GROUP BY q."username"
ORDER BY "number_of_historical_nodes" DESC
LIMIT 3;