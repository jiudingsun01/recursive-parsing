WITH families_with_multiple_applications AS (
    SELECT 
        "family_id"
    FROM 
        PATENTS.PATENTS.PUBLICATIONS
    GROUP BY 
        "family_id"
    HAVING 
        COUNT(DISTINCT "application_number") > 1        -- families with more than one distinct application
)

SELECT 
    COUNT(*) AS "NUM_CN_GRANTED_2010_2023_IN_MULTI_APP_FAMILIES"
FROM 
    PATENTS.PATENTS.PUBLICATIONS AS p
WHERE 
    p."country_code" = 'CN'                              -- Chinese patents
    AND p."grant_date" BETWEEN 20100101 AND 20231231     -- granted between 2010-01-01 and 2023-12-31
    AND p."family_id" IN (SELECT "family_id" 
                          FROM families_with_multiple_applications);