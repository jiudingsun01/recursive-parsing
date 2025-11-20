SELECT 
    ipc4 AS "most_common_ipc4",
    COUNT(DISTINCT "publication_number") AS "patent_count"
FROM (
    SELECT 
        p."publication_number",
        SUBSTR(f.value:"code"::STRING, 1, 4) AS ipc4
    FROM 
        PATENTS.PATENTS.PUBLICATIONS AS p,
        LATERAL FLATTEN(INPUT => p."ipc") AS f
    WHERE 
        p."country_code" = 'US'                 -- US patents only
        AND p."kind_code" = 'B2'                -- Utility patent grants
        AND p."grant_date" BETWEEN 20220601 AND 20220831  -- June–August 2022
) AS sub
GROUP BY 
    ipc4
ORDER BY 
    "patent_count" DESC
LIMIT 1;