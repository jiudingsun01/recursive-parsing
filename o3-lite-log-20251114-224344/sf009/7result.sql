/*  Building-classification comparison for Amsterdam vs. Rotterdam              */
/*  Uses address information in CONTAINS_ADDRESSES to assign buildings to city. */

WITH buildings_with_city AS (
    SELECT
        INITCAP(LOWER(f.value:"addr:city"::string))               AS "CITY",
        TRIM(b."CLASS")                                           AS "CLASS",
        TRIM(b."SUBCLASS")                                        AS "SUBCLASS",
        TRY_TO_DECIMAL(b."SURFACE_AREA_SQ_M")                     AS "SURFACE_AREA_SQ_M"
    FROM NETHERLANDS_OPEN_MAP_DATA.NETHERLANDS.V_BUILDING AS b
    ,    LATERAL FLATTEN(INPUT => TRY_PARSE_JSON(b."CONTAINS_ADDRESSES")) AS f
    WHERE f.value IS NOT NULL
      AND LOWER(f.value:"addr:city"::string) IN ('amsterdam','rotterdam')
),

city_agg AS (
    SELECT
        "CITY",
        "CLASS",
        "SUBCLASS",
        SUM("SURFACE_AREA_SQ_M")                  AS "TOTAL_SURFACE_AREA_SQ_M",
        COUNT(*)                                  AS "BUILDING_COUNT"
    FROM   buildings_with_city
    GROUP  BY "CITY","CLASS","SUBCLASS"
),

amsterdam AS (
    SELECT *
    FROM   city_agg
    WHERE  "CITY" = 'Amsterdam'
),
rotterdam AS (
    SELECT *
    FROM   city_agg
    WHERE  "CITY" = 'Rotterdam'
)

SELECT
    COALESCE(a."CLASS", r."CLASS")                              AS "BUILDING_CLASS",
    COALESCE(a."SUBCLASS", r."SUBCLASS")                        AS "BUILDING_SUBCLASS",

    ROUND(COALESCE(a."TOTAL_SURFACE_AREA_SQ_M", 0), 4)          AS "AMSTERDAM_TOTAL_SURFACE_SQ_M",
    COALESCE(a."BUILDING_COUNT", 0)                             AS "AMSTERDAM_BUILDING_COUNT",

    ROUND(COALESCE(r."TOTAL_SURFACE_AREA_SQ_M", 0), 4)          AS "ROTTERDAM_TOTAL_SURFACE_SQ_M",
    COALESCE(r."BUILDING_COUNT", 0)                             AS "ROTTERDAM_BUILDING_COUNT"

FROM amsterdam a
FULL JOIN rotterdam r
       ON a."CLASS" = r."CLASS"
      AND a."SUBCLASS" = r."SUBCLASS"

ORDER BY
    "BUILDING_CLASS" ASC,
    "BUILDING_SUBCLASS" ASC;