--  Top-10 northern-most addresses in the geographically-largest ZIP code area in Florida
WITH fl_zip_codes AS (   -- 1.  ZIP codes that belong to Florida
    SELECT DISTINCT gr."GEO_ID"
    FROM US_ADDRESSES__POI.CYBERSYN.GEOGRAPHY_RELATIONSHIPS gr
    WHERE gr."RELATED_GEO_ID" = 'geoId/12'              -- Florida
      AND gr."RELATED_LEVEL"  = 'State'
      AND gr."LEVEL"          = 'CensusZipCodeTabulationArea'
),
fl_zip_geometries AS (   -- 2.  WKT geometry for each FL ZIP code
    SELECT
        gc."GEO_ID",
        TRY_TO_GEOGRAPHY(gc."VALUE")       AS geom
    FROM US_ADDRESSES__POI.CYBERSYN.GEOGRAPHY_CHARACTERISTICS gc
    JOIN fl_zip_codes fz
          ON gc."GEO_ID" = fz."GEO_ID"
    WHERE gc."RELATIONSHIP_TYPE" = 'coordinates_wkt'
      AND gc."VALUE" IS NOT NULL
),
fl_zip_areas AS (        -- 3.  Calculate surface area (m²)
    SELECT
        "GEO_ID",
        ST_AREA(geom)    AS area_m2
    FROM fl_zip_geometries
    WHERE geom IS NOT NULL
),
largest_fl_zip AS (      -- 4.  Identify the largest ZIP code by area
    SELECT "GEO_ID" AS largest_zip_geoid
    FROM fl_zip_areas
    ORDER BY area_m2 DESC
    LIMIT 1
),
addresses_in_largest_zip AS (   -- 5.  Addresses within that ZIP code
    SELECT
        ua."NUMBER",
        ua."STREET",
        ua."STREET_TYPE",
        ua."LATITUDE"
    FROM US_ADDRESSES__POI.CYBERSYN.US_ADDRESSES ua
    JOIN largest_fl_zip lz
      ON ua."ID_ZIP" = lz.largest_zip_geoid
)
-- 6.  Return the 10 northern-most addresses (highest latitude)
SELECT
    "NUMBER",
    "STREET",
    "STREET_TYPE"
FROM addresses_in_largest_zip
ORDER BY "LATITUDE" DESC
LIMIT 10;