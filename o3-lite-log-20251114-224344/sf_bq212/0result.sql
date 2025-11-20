WITH us_b2_2022 AS (  -- 1)  US utility patents (kind B2) granted Jun-Sep 2022
    SELECT
        p."publication_number",
        SUBSTR(f.value:"code"::string, 1, 4) AS "ipc4"
    FROM PATENTS.PATENTS.PUBLICATIONS p,
         LATERAL FLATTEN(input => p."ipc") f
    WHERE p."country_code"  = 'US'
      AND p."kind_code"     = 'B2'
      AND p."grant_date" BETWEEN 20220601 AND 20220930
      AND p."application_kind" = 'A'          -- utility patents
),

ipc_counts AS (        -- 2)  frequency of each 4-digit IPC within a patent
    SELECT
        "publication_number",
        "ipc4",
        COUNT(*) AS "code_freq"
    FROM us_b2_2022
    GROUP BY "publication_number", "ipc4"
),

ipc_top AS (           -- 3)  select the most frequent IPC4 for every patent
    SELECT
        "publication_number",
        "ipc4",
        "code_freq",
        ROW_NUMBER() OVER (PARTITION BY "publication_number"
                           ORDER BY "code_freq" DESC, "ipc4") AS "rn"
    FROM ipc_counts
)

-- 4)  keep patents whose top IPC4 appears ≥ 10 times
SELECT
    "publication_number",
    "ipc4"
FROM ipc_top
WHERE "rn" = 1
  AND "code_freq" >= 10
ORDER BY "publication_number";