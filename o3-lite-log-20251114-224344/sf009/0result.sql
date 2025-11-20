/*--------------------------------------------------------------------
  Building classification comparison report: Amsterdam vs. Rotterdam
--------------------------------------------------------------------*/
WITH AMSTERDAM AS (
    SELECT
        "CLASS",
        "SUBCLASS",
        SUM(TRY_TO_DOUBLE("SURFACE_AREA_SQ_M")) AS "AMS_TOTAL_SURFACE_AREA_SQ_M",
        COUNT(*)                                       AS "AMS_TOTAL_BUILDINGS"
    FROM
        NETHERLANDS_OPEN_MAP_DATA.NETHERLANDS."V_BUILDING"
    WHERE
        "CONTAINS_ADDRESSES" ILIKE '%"addr:city":"Amsterdam"%'
    GROUP BY
        "CLASS",
        "SUBCLASS"
),
ROTTERDAM AS (
    SELECT
        "CLASS",
        "SUBCLASS",
        SUM(TRY_TO_DOUBLE("SURFACE_AREA_SQ_M")) AS "RTM_TOTAL_SURFACE_AREA_SQ_M",
        COUNT(*)                                       AS "RTM_TOTAL_BUILDINGS"
    FROM
        NETHERLANDS_OPEN_MAP_DATA.NETHERLANDS."V_BUILDING"
    WHERE
        "CONTAINS_ADDRESSES" ILIKE '%"addr:city":"Rotterdam"%'
    GROUP BY
        "CLASS",
        "SUBCLASS"
)

SELECT
    COALESCE(A."CLASS", R."CLASS")       AS "CLASS",
    COALESCE(A."SUBCLASS", R."SUBCLASS") AS "SUBCLASS",
    A."AMS_TOTAL_SURFACE_AREA_SQ_M"      AS "AMSTERDAM_TOTAL_SURFACE_AREA_SQ_M",
    A."AMS_TOTAL_BUILDINGS"              AS "AMSTERDAM_TOTAL_BUILDINGS",
    R."RTM_TOTAL_SURFACE_AREA_SQ_M"      AS "ROTTERDAM_TOTAL_SURFACE_AREA_SQ_M",
    R."RTM_TOTAL_BUILDINGS"              AS "ROTTERDAM_TOTAL_BUILDINGS"
FROM
    AMSTERDAM A
FULL OUTER JOIN
    ROTTERDAM R
ON
    A."CLASS" = R."CLASS"
    AND A."SUBCLASS" = R."SUBCLASS"
ORDER BY
    "CLASS" ASC,
    "SUBCLASS" ASC;