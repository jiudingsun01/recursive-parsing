WITH fl_zips AS (   -- all ZIPs fully contained in the State of Florida
    SELECT DISTINCT
           "RELATED_GEO_ID" AS "ZIP_GEO_ID"
    FROM   "US_ADDRESSES__POI"."CYBERSYN"."GEOGRAPHY_RELATIONSHIPS"
    WHERE  "GEO_ID"            = 'geoId/12'                   -- Florida
      AND  "RELATIONSHIP_TYPE" = 'Contains'
      AND  "RELATED_LEVEL"     = 'CensusZipCodeTabulationArea'
),
zip_geometries AS (   -- compute area of each Florida ZIP
    SELECT
        gc."GEO_ID"                         AS "ZIP_GEO_ID",
        ST_AREA(TO_GEOGRAPHY(gc."VALUE"))   AS "AREA_SQ_METERS"
    FROM   "US_ADDRESSES__POI"."CYBERSYN"."GEOGRAPHY_CHARACTERISTICS" gc
    JOIN   fl_zips z
      ON   gc."GEO_ID" = z."ZIP_GEO_ID"
    WHERE  gc."RELATIONSHIP_TYPE" = 'coordinates_wkt'
),
largest_zip AS (      -- identify Florida's largest ZIP code by land area
    SELECT "ZIP_GEO_ID"
    FROM   zip_geometries
    ORDER  BY "AREA_SQ_METERS" DESC
    LIMIT  1
),
zip_addresses AS (    -- all addresses inside the largest ZIP
    SELECT ua.*
    FROM   "US_ADDRESSES__POI"."CYBERSYN"."US_ADDRESSES" ua
    JOIN   largest_zip lz
      ON   ua."ID_ZIP" = lz."ZIP_GEO_ID"
),
top_addresses AS (    -- ten northern-most addresses within that ZIP
    SELECT
        "NUMBER",
        "STREET",
        "STREET_TYPE",
        "LATITUDE"
    FROM   zip_addresses
    WHERE  "LATITUDE" IS NOT NULL
    ORDER  BY "LATITUDE" DESC
    LIMIT  10
)
SELECT
    "NUMBER"       AS "ADDRESS_NUMBER",
    "STREET",
    "STREET_TYPE"
FROM   top_addresses;