WITH base AS (
    /* 1.  Pull all buildings and extract city name from the JSON-like text in "CONTAINS_ADDRESSES".
           Keep surface area as a number for later aggregation.                                      */
    SELECT
        "CLASS",
        "SUBCLASS",
        TRY_TO_NUMBER("SURFACE_AREA_SQ_M")                               AS SURFACE_AREA,
        UPPER(
            REGEXP_SUBSTR(
                "CONTAINS_ADDRESSES",
                '"addr:city":"([^"]+)"',      -- capture the value of addr:city
                1,                           -- start position
                1,                           -- first occurrence
                'e',                         -- enable regexp extended syntax
                1                            -- return first captured group
            )
        )                                                   AS CITY_RAW
    FROM NETHERLANDS_OPEN_MAP_DATA.NETHERLANDS.V_BUILDING
),

/* 2.  Keep only Amsterdam and Rotterdam records, normalising the city names. */
filtered AS (
    SELECT
        "CLASS",
        "SUBCLASS",
        SURFACE_AREA,
        CASE
            WHEN CITY_RAW = 'AMSTERDAM'  THEN 'Amsterdam'
            WHEN CITY_RAW = 'ROTTERDAM'  THEN 'Rotterdam'
        END                                                   AS CITY
    FROM base
    WHERE CITY_RAW IN ('AMSTERDAM','ROTTERDAM')
)

/* 3.  Aggregate per (class, subclass) and put Amsterdam & Rotterdam side-by-side. */
SELECT
    CLASS,
    SUBCLASS,
    COUNT_IF(CITY = 'Amsterdam')                                            AS AMSTERDAM_BUILDING_COUNT,
    SUM(CASE WHEN CITY = 'Amsterdam' THEN SURFACE_AREA END)                 AS AMSTERDAM_TOTAL_SURFACE_AREA_SQ_M,
    COUNT_IF(CITY = 'Rotterdam')                                            AS ROTTERDAM_BUILDING_COUNT,
    SUM(CASE WHEN CITY = 'Rotterdam' THEN SURFACE_AREA END)                 AS ROTTERDAM_TOTAL_SURFACE_AREA_SQ_M
FROM filtered
GROUP BY
    CLASS,
    SUBCLASS
ORDER BY
    CLASS ASC,
    SUBCLASS ASC;