/*--------------------------------------------------------------------
  Building Classification Comparison Report
  Amsterdam vs. Rotterdam
  Optimised to avoid full-table JSON parsing by first pre-filtering on
  simple text patterns, then extracting city names with REGEXP_SUBSTR.
--------------------------------------------------------------------*/
WITH city_prefilter AS (   -- Quickly keep only rows that mention Amsterdam or Rotterdam
    SELECT
        "CLASS",
        "SUBCLASS",
        "SURFACE_AREA_SQ_M",
        "CONTAINS_ADDRESSES"
    FROM NETHERLANDS_OPEN_MAP_DATA.NETHERLANDS.V_BUILDING
    WHERE "CONTAINS_ADDRESSES" ILIKE '%"addr:city":"Amsterdam"%'
       OR "CONTAINS_ADDRESSES" ILIKE '%"addr:city":"Rotterdam"%'
), parsed AS (             -- Extract clean CITY value & numeric surface area
    SELECT
        "CLASS",
        "SUBCLASS",
        COALESCE(TRY_TO_DOUBLE("SURFACE_AREA_SQ_M"), 0) AS surface_area,
        UPPER(
            REGEXP_SUBSTR("CONTAINS_ADDRESSES",
                          '"addr:city":"([^"]+)"',             -- capture city name
                          1,                                   -- start position
                          1,                                   -- occurrence
                          'e',                                 -- regexp params
                          1)                                   -- return first capture group
        ) AS "CITY"
    FROM city_prefilter
)
SELECT
    "CLASS",
    "SUBCLASS",
    
    /* Aggregations for Amsterdam */
    ROUND(SUM(CASE WHEN "CITY" = 'AMSTERDAM' THEN surface_area ELSE 0 END), 4)
        AS "AMSTERDAM_TOTAL_SURFACE_SQ_M",
    SUM(CASE WHEN "CITY" = 'AMSTERDAM' THEN 1 ELSE 0 END)
        AS "AMSTERDAM_TOTAL_BUILDINGS",
    
    /* Aggregations for Rotterdam */
    ROUND(SUM(CASE WHEN "CITY" = 'ROTTERDAM' THEN surface_area ELSE 0 END), 4)
        AS "ROTTERDAM_TOTAL_SURFACE_SQ_M",
    SUM(CASE WHEN "CITY" = 'ROTTERDAM' THEN 1 ELSE 0 END)
        AS "ROTTERDAM_TOTAL_BUILDINGS"
FROM   parsed
GROUP  BY "CLASS", "SUBCLASS"
ORDER  BY "CLASS", "SUBCLASS";