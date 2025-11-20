WITH filtered_publications AS (
    SELECT 
        "ipc"
    FROM 
        PATENTS.PATENTS.PUBLICATIONS
    WHERE 
        "country_code" = 'US'            -- U.S. patents
        AND "kind_code" = 'B2'           -- Utility patent grants
        AND "grant_date" BETWEEN 20220601 AND 20220831   -- June-August 2022
), ipc_expanded AS (
    SELECT 
        SUBSTR(f.value:"code"::STRING, 1, 4) AS "ipc4"
    FROM 
        filtered_publications,
        LATERAL FLATTEN(input => "ipc") AS f            -- explode IPC array
    WHERE 
        f.value:"code" IS NOT NULL
)
SELECT 
    "ipc4",
    COUNT(*) AS "ipc4_count"
FROM 
    ipc_expanded
GROUP BY 
    "ipc4"
ORDER BY 
    "ipc4_count" DESC
LIMIT 1;