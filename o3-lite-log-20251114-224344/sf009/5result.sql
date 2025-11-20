SELECT
    COALESCE("CLASS", 'Unknown')    AS "BUILDING_CLASS",
    COALESCE("SUBCLASS", 'Unknown') AS "BUILDING_SUBCLASS",

    /*  ---  Amsterdam  --- */
    ROUND(
        SUM(
            CASE 
                WHEN "CONTAINS_ADDRESSES" ILIKE '%"addr:city":"Amsterdam"%' 
                THEN TRY_TO_NUMBER("SURFACE_AREA_SQ_M") 
                ELSE 0 
            END
        ), 4
    )                               AS "AMSTERDAM_TOTAL_SURFACE_AREA_SQ_M",
    COUNT_IF(
        "CONTAINS_ADDRESSES" ILIKE '%"addr:city":"Amsterdam"%'
    )                                AS "AMSTERDAM_BUILDING_COUNT",

    /*  ---  Rotterdam  --- */
    ROUND(
        SUM(
            CASE 
                WHEN "CONTAINS_ADDRESSES" ILIKE '%"addr:city":"Rotterdam"%' 
                THEN TRY_TO_NUMBER("SURFACE_AREA_SQ_M") 
                ELSE 0 
            END
        ), 4
    )                               AS "ROTTERDAM_TOTAL_SURFACE_AREA_SQ_M",
    COUNT_IF(
        "CONTAINS_ADDRESSES" ILIKE '%"addr:city":"Rotterdam"%'
    )                                AS "ROTTERDAM_BUILDING_COUNT"

FROM
    NETHERLANDS_OPEN_MAP_DATA.NETHERLANDS.V_BUILDING
WHERE
    "CONTAINS_ADDRESSES" IS NOT NULL
    AND (
            "CONTAINS_ADDRESSES" ILIKE '%"addr:city":"Amsterdam"%'
         OR "CONTAINS_ADDRESSES" ILIKE '%"addr:city":"Rotterdam"%'
        )
GROUP BY
    "CLASS",
    "SUBCLASS"
ORDER BY
    "BUILDING_CLASS",
    "BUILDING_SUBCLASS";