WITH us_b2_2022 AS (           -- 1)  limit to U.S. utility patents (kind B2) granted Jun-Sep 2022
    SELECT
        "publication_number",
        "ipc"
    FROM PATENTS.PATENTS.PUBLICATIONS
    WHERE "country_code"    = 'US'
      AND "kind_code"       = 'B2'
      AND "application_kind"= 'A'          -- utility patents
      AND "grant_date" BETWEEN 20220601 AND 20220930
),
ipc_expanded AS (              -- 2)  explode IPC list and keep the 4-digit code
    SELECT
        p."publication_number",
        SUBSTR(f.value:"code"::TEXT,1,4)  AS ipc4
    FROM us_b2_2022 p,
         LATERAL FLATTEN( input => p."ipc") f
    WHERE f.value:"code" IS NOT NULL
),
ipc_counts AS (                -- 3)  count occurrences of each IPC4 per patent
    SELECT
        "publication_number",
        ipc4,
        COUNT(*) AS ipc4_count
    FROM ipc_expanded
    GROUP BY
        "publication_number",
        ipc4
),
top_ipc_per_patent AS (        -- 4)  pick the most-frequent IPC4 for every patent
    SELECT
        *,
        ROW_NUMBER() OVER (PARTITION BY "publication_number"
                           ORDER BY ipc4_count DESC, ipc4 ASC) AS rn
    FROM ipc_counts
)

-- 5)  return patents whose most-frequent IPC4 appears ≥10 times
SELECT
    "publication_number",
    ipc4  AS ipc4_code
FROM top_ipc_per_patent
WHERE rn = 1
  AND ipc4_count >= 10
ORDER BY "publication_number";