WITH fl_addresses AS (
    SELECT *
    FROM "US_ADDRESSES__POI"."CYBERSYN"."US_ADDRESSES"
    WHERE "STATE" = 'FL'
),
zip_counts AS (
    SELECT "ZIP",
           COUNT(*) AS "ADDRESS_COUNT"
    FROM fl_addresses
    GROUP BY "ZIP"
    ORDER BY "ADDRESS_COUNT" DESC
    LIMIT 1
),
largest_zip AS (
    SELECT "ZIP"
    FROM zip_counts
),
ranked_addresses AS (
    SELECT
        "NUMBER",
        "STREET",
        "STREET_TYPE",
        "LATITUDE",
        ROW_NUMBER() OVER (ORDER BY "LATITUDE" DESC) AS "RN"
    FROM fl_addresses
    WHERE "ZIP" = (SELECT "ZIP" FROM largest_zip)
)
SELECT
    "NUMBER"        AS "ADDRESS_NUMBER",
    "STREET"        AS "STREET_NAME",
    "STREET_TYPE"   AS "STREET_TYPE"
FROM ranked_addresses
WHERE "RN" <= 10
ORDER BY "RN";