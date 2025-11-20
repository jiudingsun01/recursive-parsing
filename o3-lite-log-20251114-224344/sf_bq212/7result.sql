WITH us_b2_patents AS (
    SELECT 
        "publication_number",
        "ipc"
    FROM PATENTS.PATENTS.PUBLICATIONS
    WHERE "country_code"      = 'US'
      AND "kind_code"         = 'B2'
      AND "grant_date" BETWEEN 20220601 AND 20220930
),

ipc_flat AS (
    /* explode the IPC array and take the first 4 characters of each code */
    SELECT  
        p."publication_number",
        SUBSTR(f.value:"code"::STRING, 1, 4) AS ipc4
    FROM us_b2_patents p,
         LATERAL FLATTEN(input => p."ipc") AS f
    WHERE f.value:"code" IS NOT NULL
),

ipc_counts AS (
    /* count occurrences of each IPC4 per patent */
    SELECT
        "publication_number",
        ipc4,
        COUNT(*) AS cnt
    FROM ipc_flat
    GROUP BY 
        "publication_number",
        ipc4
),

ranked_ipc AS (
    /* pick the most frequent IPC4 per patent, breaking ties alphabetically */
    SELECT
        "publication_number",
        ipc4,
        cnt,
        ROW_NUMBER() OVER (
            PARTITION BY "publication_number"
            ORDER BY cnt DESC, ipc4
        ) AS rn
    FROM ipc_counts
)

SELECT
    "publication_number",
    ipc4 AS "IPC4_code"
FROM ranked_ipc
WHERE rn = 1        -- keep only the most frequent IPC4 for each patent
  AND cnt >= 10     -- ensure the IPC4 appears 10 or more times within that patent
ORDER BY 
    "publication_number";