WITH filtered_publications AS (
    SELECT 
        p."publication_number",
        p."ipc"
    FROM PATENTS.PATENTS.PUBLICATIONS p
    WHERE p."country_code" = 'US'
      AND p."kind_code"  = 'B2'
      AND p."application_kind" = 'A'      -- utility patents
      AND p."grant_date" BETWEEN 20220601 AND 20220831   -- June-August 2022
),               
ipc_codes AS (    
    SELECT 
        SUBSTR(ipc_item.value:"code"::string, 1, 4) AS ipc4
    FROM filtered_publications fp,
         LATERAL FLATTEN(input => fp."ipc") AS ipc_item
    WHERE ipc_item.value:"code" IS NOT NULL
)               
SELECT 
    ipc4,
    COUNT(*) AS occurrence_count
FROM ipc_codes
GROUP BY ipc4
ORDER BY occurrence_count DESC
LIMIT 1;