SELECT 
    ipc4,
    COUNT(*) AS publication_count
FROM (
    SELECT 
        SUBSTRING(f.value:"code"::STRING, 1, 4) AS ipc4
    FROM 
        PATENTS.PATENTS.PUBLICATIONS p
        , LATERAL FLATTEN(input => p."ipc") f
    WHERE 
        p."country_code"   = 'US'
        AND p."kind_code"  = 'B2'          -- US B2 (utility patent grants)
        AND p."application_kind" = 'A'     -- Utility patents
        AND p."grant_date" BETWEEN 20220601 AND 20220831  -- June-August 2022
) AS codes
WHERE 
    ipc4 IS NOT NULL 
    AND ipc4 <> ''
GROUP BY 
    ipc4
ORDER BY 
    publication_count DESC
LIMIT 1;