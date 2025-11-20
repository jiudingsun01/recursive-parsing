/*---------------------------------------------------------------------
  Building Classification Comparison Report : Amsterdam vs. Rotterdam
---------------------------------------------------------------------*/
WITH FILTERED_BUILDINGS AS (   -- keep only records that reference Amsterdam or Rotterdam
    SELECT
        "ID",
        "CLASS",
        "SUBCLASS",
        TRY_TO_DOUBLE("SURFACE_AREA_SQ_M") AS SURFACE_AREA_SQ_M,
        CASE
            WHEN "CONTAINS_ADDRESSES" ILIKE '%"addr:city":"Amsterdam"%'  THEN 'amsterdam'
            WHEN "CONTAINS_ADDRESSES" ILIKE '%"addr:city":"Rotterdam"%'  THEN 'rotterdam'
        END AS CITY
    FROM NETHERLANDS_OPEN_MAP_DATA.NETHERLANDS.V_BUILDING
    WHERE "CONTAINS_ADDRESSES" IS NOT NULL
      AND (   "CONTAINS_ADDRESSES" ILIKE '%"addr:city":"Amsterdam"%'
           OR "CONTAINS_ADDRESSES" ILIKE '%"addr:city":"Rotterdam"%')
)

SELECT
    "CLASS",
    "SUBCLASS",
    
    /* Amsterdam metrics */
    ROUND( SUM( CASE WHEN CITY = 'amsterdam' THEN COALESCE(SURFACE_AREA_SQ_M,0) END ), 4 )
        AS "AMSTERDAM_TOTAL_SURFACE_AREA_SQ_M",
    COUNT( DISTINCT CASE WHEN CITY = 'amsterdam' THEN "ID" END )
        AS "AMSTERDAM_BUILDING_COUNT",
    
    /* Rotterdam metrics */
    ROUND( SUM( CASE WHEN CITY = 'rotterdam' THEN COALESCE(SURFACE_AREA_SQ_M,0) END ), 4 )
        AS "ROTTERDAM_TOTAL_SURFACE_AREA_SQ_M",
    COUNT( DISTINCT CASE WHEN CITY = 'rotterdam' THEN "ID" END )
        AS "ROTTERDAM_BUILDING_COUNT"
        
FROM FILTERED_BUILDINGS
GROUP BY
    "CLASS",
    "SUBCLASS"
ORDER BY
    "CLASS",
    "SUBCLASS";