WITH zip_counts AS (
    SELECT
        "ZIP",
        COUNT(*) AS "ADDRESS_COUNT",
        RANK() OVER (ORDER BY COUNT(*) DESC) AS "ZIP_RANK"
    FROM
        US_ADDRESSES__POI.CYBERSYN.US_ADDRESSES
    WHERE
        "STATE" = 'FL'
    GROUP BY
        "ZIP"
),
largest_zip AS (
    SELECT
        "ZIP"
    FROM
        zip_counts
    WHERE
        "ZIP_RANK" = 1
)
SELECT
    ua."NUMBER"  AS "ADDRESS_NUMBER",
    ua."STREET"  AS "STREET_NAME",
    ua."STREET_TYPE" AS "STREET_TYPE"
FROM
    US_ADDRESSES__POI.CYBERSYN.US_ADDRESSES ua
JOIN
    largest_zip lz
    ON ua."ZIP" = lz."ZIP"
WHERE
    ua."STATE" = 'FL'
ORDER BY
    ua."LATITUDE" DESC
LIMIT 10;