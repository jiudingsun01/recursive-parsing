WITH ipc_counts AS (
    SELECT  
        p."publication_number",
        SUBSTR(f.value:"code"::STRING, 1, 4) AS "ipc4",
        COUNT(*) AS "ipc4_count",
        ROW_NUMBER() OVER (
            PARTITION BY p."publication_number" 
            ORDER BY COUNT(*) DESC, SUBSTR(f.value:"code"::STRING, 1, 4)
        ) AS rn
    FROM PATENTS.PATENTS.PUBLICATIONS AS p,
         LATERAL FLATTEN(input => p."ipc") AS f
    WHERE 
        p."country_code" = 'US'                 -- United States patents
        AND p."kind_code" = 'B2'                -- B2 (granted utility patents)
        AND p."application_kind" = 'A'          -- Utility patents
        AND p."grant_date" BETWEEN 20220601 AND 20220930  -- Granted Jun-Sep 2022
    GROUP BY 
        p."publication_number",
        SUBSTR(f.value:"code"::STRING, 1, 4)
)
SELECT 
    "publication_number",
    "ipc4"
FROM 
    ipc_counts
WHERE 
    rn = 1              -- most frequent IPC4 per patent
    AND "ipc4_count" >= 10   -- appears 10 or more times within that patent
ORDER BY 
    "publication_number";