WITH florida_zip_codes AS (          -- all Florida ZIP (ZCTA) geo_ids
    SELECT DISTINCT "RELATED_GEO_ID" AS "ZIP_GEO_ID"
    FROM US_ADDRESSES__POI.CYBERSYN.GEOGRAPHY_RELATIONSHIPS
    WHERE "GEO_ID" = 'geoId/12'                    -- Florida state GEO_ID
      AND "RELATIONSHIP_TYPE" = 'Contains'
      AND "RELATED_LEVEL" = 'CensusZipCodeTabulationArea'
),
zip_geometries AS (                  -- geometry (WKT) for those ZIPs
    SELECT 
        gc."GEO_ID"       AS "ZIP_GEO_ID",
        gc."VALUE"        AS "WKT"
    FROM US_ADDRESSES__POI.CYBERSYN.GEOGRAPHY_CHARACTERISTICS gc
    JOIN florida_zip_codes f
      ON gc."GEO_ID" = f."ZIP_GEO_ID"
    WHERE gc."RELATIONSHIP_TYPE" = 'coordinates_wkt'
),
zip_areas AS (                       -- calculate geodesic area per ZIP
    SELECT 
        "ZIP_GEO_ID",
        ST_AREA(TO_GEOGRAPHY("WKT")) AS "AREA_M2"
    FROM zip_geometries
),
largest_zip AS (                     -- identify the largest FL ZIP by area
    SELECT "ZIP_GEO_ID"
    FROM zip_areas
    ORDER BY "AREA_M2" DESC
    LIMIT 1
),
addresses_in_largest_zip AS (        -- all addresses within that ZIP
    SELECT 
        a."NUMBER",
        a."STREET",
        a."STREET_TYPE",
        a."LATITUDE"
    FROM US_ADDRESSES__POI.CYBERSYN.US_ADDRESSES a
    JOIN largest_zip l
      ON a."ID_ZIP" = l."ZIP_GEO_ID"
    WHERE a."LATITUDE" IS NOT NULL
)
-- final selection: 10 northern-most addresses
SELECT 
    "NUMBER"       AS "ADDRESS_NUMBER",
    "STREET",
    "STREET_TYPE"
FROM addresses_in_largest_zip
ORDER BY "LATITUDE" DESC
LIMIT 10;