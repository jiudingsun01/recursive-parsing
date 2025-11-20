/*-------------------------------------------------------------
  Building classification comparison : Amsterdam vs. Rotterdam
  (address-based filtering – avoids expensive spatial operation)
--------------------------------------------------------------*/
WITH filtered_buildings AS (
    /* 1. Pre-filter to records that mention Amsterdam or Rotterdam
          in the JSON string to reduce data scanned               */
    SELECT
        "CLASS",
        "SUBCLASS",
        "SURFACE_AREA_SQ_M",
        "CONTAINS_ADDRESSES"
    FROM NETHERLANDS_OPEN_MAP_DATA.NETHERLANDS.V_BUILDING
    WHERE "CONTAINS_ADDRESSES" ILIKE '%"addr:city":"Amsterdam"%'
       OR "CONTAINS_ADDRESSES" ILIKE '%"addr:city":"Rotterdam"%'
), parsed AS (
    /* 2. Parse the first address object to get the city name      */
    SELECT
        COALESCE("CLASS",    'Unknown')                              AS BUILDING_CLASS,
        COALESCE("SUBCLASS", 'Unknown')                              AS BUILDING_SUBCLASS,
        TRY_TO_NUMBER("SURFACE_AREA_SQ_M")                           AS SURFACE_AREA,
        UPPER(TRIM( (TRY_PARSE_JSON("CONTAINS_ADDRESSES")[0]:"addr:city")::STRING )) 
                                                                    AS CITY
    FROM   filtered_buildings
    WHERE  CITY IN ('AMSTERDAM','ROTTERDAM')
), agg AS (
    /* 3. Aggregate per class, subclass and city                    */
    SELECT
        BUILDING_CLASS,
        BUILDING_SUBCLASS,
        CITY,
        COUNT(*)            AS TOTAL_BUILDINGS,
        SUM(SURFACE_AREA)   AS TOTAL_SURFACE_AREA_SQ_M
    FROM parsed
    GROUP BY
        BUILDING_CLASS,
        BUILDING_SUBCLASS,
        CITY
)
/* 4. Pivot Amsterdam vs. Rotterdam                                */
SELECT
    BUILDING_CLASS,
    BUILDING_SUBCLASS,

    /* Amsterdam stats */
    COALESCE(MAX(CASE WHEN CITY = 'AMSTERDAM' THEN TOTAL_BUILDINGS END), 0) 
        AS AMSTERDAM_TOTAL_BUILDINGS,
    COALESCE(MAX(CASE WHEN CITY = 'AMSTERDAM' THEN TOTAL_SURFACE_AREA_SQ_M END), 0) 
        AS AMSTERDAM_TOTAL_SURFACE_AREA_SQ_M,

    /* Rotterdam stats */
    COALESCE(MAX(CASE WHEN CITY = 'ROTTERDAM' THEN TOTAL_BUILDINGS END), 0) 
        AS ROTTERDAM_TOTAL_BUILDINGS,
    COALESCE(MAX(CASE WHEN CITY = 'ROTTERDAM' THEN TOTAL_SURFACE_AREA_SQ_M END), 0) 
        AS ROTTERDAM_TOTAL_SURFACE_AREA_SQ_M

FROM agg
GROUP BY
    BUILDING_CLASS,
    BUILDING_SUBCLASS
ORDER BY
    BUILDING_CLASS,
    BUILDING_SUBCLASS;