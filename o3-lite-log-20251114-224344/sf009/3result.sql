WITH city_buildings AS (
    SELECT
        "CLASS",
        "SUBCLASS",
        TO_NUMBER("SURFACE_AREA_SQ_M") AS surface_area,
        CASE
            WHEN "CONTAINS_ADDRESSES" ILIKE '%"addr:city":"Amsterdam"%' THEN 'Amsterdam'
            WHEN "CONTAINS_ADDRESSES" ILIKE '%"addr:city":"Rotterdam"%' THEN 'Rotterdam'
        END AS city
    FROM NETHERLANDS_OPEN_MAP_DATA.NETHERLANDS.V_BUILDING
    WHERE "CONTAINS_ADDRESSES" IS NOT NULL
      AND (
              "CONTAINS_ADDRESSES" ILIKE '%"addr:city":"Amsterdam"%'
           OR "CONTAINS_ADDRESSES" ILIKE '%"addr:city":"Rotterdam"%'
          )
),
aggregated AS (
    SELECT
        city,
        "CLASS",
        "SUBCLASS",
        SUM(surface_area)                      AS total_surface_area_sq_m,
        COUNT(*)                               AS building_count
    FROM city_buildings
    GROUP BY city, "CLASS", "SUBCLASS"
),
amsterdam AS (
    SELECT
        "CLASS",
        "SUBCLASS",
        total_surface_area_sq_m,
        building_count
    FROM aggregated
    WHERE city = 'Amsterdam'
),
rotterdam AS (
    SELECT
        "CLASS",
        "SUBCLASS",
        total_surface_area_sq_m,
        building_count
    FROM aggregated
    WHERE city = 'Rotterdam'
)
SELECT
    COALESCE(a."CLASS", r."CLASS")                       AS "CLASS",
    COALESCE(a."SUBCLASS", r."SUBCLASS")                 AS "SUBCLASS",
    a.total_surface_area_sq_m        AS "AMSTERDAM_TOTAL_SURFACE_AREA_SQ_M",
    a.building_count                 AS "AMSTERDAM_BUILDING_COUNT",
    r.total_surface_area_sq_m        AS "ROTTERDAM_TOTAL_SURFACE_AREA_SQ_M",
    r.building_count                 AS "ROTTERDAM_BUILDING_COUNT"
FROM amsterdam a
FULL JOIN rotterdam r
       ON  NVL(a."CLASS", '')   = NVL(r."CLASS", '')
       AND NVL(a."SUBCLASS",'') = NVL(r."SUBCLASS",'')
ORDER BY
    "CLASS",
    "SUBCLASS";