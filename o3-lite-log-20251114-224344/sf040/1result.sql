WITH fl_zips AS (   -- ZIP codes that are fully contained in Florida (geoId/12)
    SELECT DISTINCT "RELATED_GEO_ID" AS "ZIP_GEO_ID"
    FROM US_ADDRESSES__POI.CYBERSYN.GEOGRAPHY_RELATIONSHIPS
    WHERE "GEO_ID" = 'geoId/12'
      AND "RELATIONSHIP_TYPE" = 'Contains'
      AND "RELATED_GEO_ID" LIKE 'zip/%'
),
zip_wkts AS (       -- WKT polygons for those ZIP codes
    SELECT
        gc."GEO_ID"  AS "ZIP_GEO_ID",
        gc."VALUE"   AS "WKT"
    FROM US_ADDRESSES__POI.CYBERSYN.GEOGRAPHY_CHARACTERISTICS gc
    JOIN fl_zips f
      ON gc."GEO_ID" = f."ZIP_GEO_ID"
    WHERE gc."RELATIONSHIP_TYPE" = 'coordinates_wkt'
),
zip_areas AS (      -- Area (m²) for each ZIP code
    SELECT
        "ZIP_GEO_ID",
        ST_AREA(TRY_TO_GEOGRAPHY("WKT")) AS "AREA_SQ_M"
    FROM zip_wkts
),
largest_zip AS (    -- Florida ZIP with the largest area
    SELECT "ZIP_GEO_ID"
    FROM zip_areas
    QUALIFY ROW_NUMBER() OVER (ORDER BY "AREA_SQ_M" DESC NULLS LAST) = 1
),
zip_addresses AS (  -- All addresses in that ZIP
    SELECT
        ua."NUMBER",
        ua."STREET",
        ua."STREET_TYPE",
        ua."LATITUDE"
    FROM US_ADDRESSES__POI.CYBERSYN.US_ADDRESSES ua
    JOIN largest_zip l
      ON ua."ID_ZIP" = l."ZIP_GEO_ID"
    WHERE ua."LATITUDE" IS NOT NULL
)
SELECT
    "NUMBER"      AS "ADDRESS_NUMBER",
    "STREET"      AS "STREET_NAME",
    "STREET_TYPE"
FROM zip_addresses
ORDER BY "LATITUDE" DESC
LIMIT 10;