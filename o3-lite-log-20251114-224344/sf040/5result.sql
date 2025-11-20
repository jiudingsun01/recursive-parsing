WITH fl_zips AS (   -- 1. ZIP codes that overlap the state of Florida
    SELECT DISTINCT
           gr."GEO_ID"                      -- e.g., zip/33033
    FROM US_ADDRESSES__POI.CYBERSYN.GEOGRAPHY_RELATIONSHIPS gr
    WHERE gr."RELATED_GEO_ID"   = 'geoId/12'               -- Florida
      AND gr."RELATED_LEVEL"    = 'State'
      AND gr."LEVEL"            = 'CensusZipCodeTabulationArea'
      AND gr."RELATIONSHIP_TYPE"= 'Overlaps'
),
fl_zip_geometries AS (   -- 2.  Geometry (WKT) for those ZIP codes
    SELECT
        gc."GEO_ID",
        gc."VALUE"                                   AS wkt
    FROM fl_zips z
    JOIN US_ADDRESSES__POI.CYBERSYN.GEOGRAPHY_CHARACTERISTICS gc
          ON gc."GEO_ID"            = z."GEO_ID"
         AND gc."RELATIONSHIP_TYPE" = 'coordinates_wkt'
),
zip_areas AS (           -- 3.  Surface area of each ZIP (in square metres)
    SELECT
        "GEO_ID",
        ST_AREA(TO_GEOGRAPHY(wkt))    AS area_m2
    FROM fl_zip_geometries
),
largest_fl_zip AS (      -- 4.  The largest-area Florida ZIP code
    SELECT
        SPLIT_PART("GEO_ID", '/', 2)  AS "ZIP"
    FROM zip_areas
    ORDER BY area_m2 DESC
    LIMIT 1
),
top_northern_addresses AS (  -- 5.  Ten northern-most addresses in that ZIP
    SELECT
        ua."NUMBER"      AS address_number,
        ua."STREET"      AS street_name,
        ua."STREET_TYPE" AS street_type,
        ua."LATITUDE"
    FROM US_ADDRESSES__POI.CYBERSYN.US_ADDRESSES ua
    JOIN largest_fl_zip lz
      ON ua."ZIP"   = lz."ZIP"
    WHERE ua."STATE" = 'FL'
    ORDER BY ua."LATITUDE" DESC
    LIMIT 10
)
SELECT
    address_number,
    street_name,
    street_type
FROM top_northern_addresses;