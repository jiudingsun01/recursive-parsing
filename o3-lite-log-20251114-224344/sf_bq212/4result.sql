WITH base AS (
    -- 1.  US utility patents (kind code 'B2') granted between 2022-06-01 and 2022-09-30
    SELECT *
    FROM PATENTS.PATENTS.PUBLICATIONS
    WHERE "country_code"     = 'US'
      AND "kind_code"        = 'B2'
      AND "application_kind" = 'A'          -- utility patents
      AND "grant_date" BETWEEN 20220601 AND 20220930
),
filtered_ipc AS (
    -- 2.  Extract 4-digit IPC codes for each publication
    SELECT
        b."publication_number",
        SUBSTR( (ipc_item.value:"code")::STRING , 1 , 4 ) AS ipc4
    FROM base AS b
    ,    LATERAL FLATTEN(input => b."ipc") AS ipc_item
    WHERE ipc_item.value:"code" IS NOT NULL
),
per_patent_ipc4_counts AS (
    -- 3.  Count occurrences of each IPC4 within every patent
    SELECT
        "publication_number",
        ipc4,
        COUNT(*) AS ipc4_count_in_patent
    FROM filtered_ipc
    GROUP BY
        "publication_number",
        ipc4
),
dominant_ipc4_per_patent AS (
    -- 4.  Identify the most frequent IPC4 for every patent
    SELECT
        "publication_number",
        ipc4,
        ROW_NUMBER() OVER (
            PARTITION BY "publication_number"
            ORDER BY ipc4_count_in_patent DESC, ipc4
        ) AS rn
    FROM per_patent_ipc4_counts
),
selected_patent_ipc4 AS (
    -- 5.  Keep only the dominant IPC4 per patent (rn = 1)
    SELECT
        "publication_number",
        ipc4
    FROM dominant_ipc4_per_patent
    WHERE rn = 1
),
ipc4_frequency AS (
    -- 6.  Retain IPC4 codes that are dominant for at least 10 patents
    SELECT
        ipc4,
        COUNT(*) AS patent_count_with_ipc4
    FROM selected_patent_ipc4
    GROUP BY ipc4
    HAVING COUNT(*) >= 10
)
-- 7.  Final output: publication numbers and their (frequent) dominant IPC4 codes
SELECT
    s."publication_number",
    s.ipc4 AS "IPC4"
FROM selected_patent_ipc4 AS s
JOIN ipc4_frequency AS f
  ON s.ipc4 = f.ipc4
ORDER BY
    s.ipc4,
    s."publication_number";