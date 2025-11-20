WITH multi_app_families AS (
    SELECT
        "family_id"
    FROM PATENTS.PATENTS.PUBLICATIONS
    GROUP BY
        "family_id"
    HAVING
        COUNT(DISTINCT "application_number") > 1          -- families with more than one distinct application
)

SELECT
    COUNT(DISTINCT "publication_number") AS "cn_granted_patent_count"
FROM
    PATENTS.PATENTS.PUBLICATIONS AS p
WHERE
        p."country_code" = 'CN'                           -- Chinese patents
    AND p."grant_date" BETWEEN 20100101 AND 20231231      -- granted between 2010-01-01 and 2023-12-31
    AND p."family_id" IN (SELECT "family_id" FROM multi_app_families);