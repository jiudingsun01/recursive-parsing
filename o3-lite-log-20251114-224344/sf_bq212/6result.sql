/*  Most–frequent IPC4 codes for U.S. utility patents (kind code B2) granted
    between 1 June 2022 and 30 September 2022.  
    Return only those patents whose modal IPC4 appears at least 10 times. */
WITH filtered_pubs AS (   -- patents satisfying country/kind/date conditions
    SELECT
        "publication_number",
        "ipc"
    FROM PATENTS.PATENTS.PUBLICATIONS
    WHERE "country_code"      = 'US'
      AND "kind_code"         = 'B2'        -- granted U.S. utility patents
      AND "application_kind"  = 'A'
      AND "grant_date" BETWEEN 20220601 AND 20220930
),
ipc_tokens AS (            -- explode IPC list and keep the 4-digit code prefix
    SELECT
        p."publication_number",
        SUBSTR(f.value:"code"::string, 1, 4) AS ipc4
    FROM filtered_pubs p,
         LATERAL FLATTEN(input => p."ipc") f
    WHERE f.value:"code" IS NOT NULL
          AND LENGTH(f.value:"code"::string) >= 4
),
ipc_counts AS (            -- count occurrences of each IPC4 within a patent
    SELECT
        "publication_number",
        ipc4,
        COUNT(*) AS cnt
    FROM ipc_tokens
    GROUP BY "publication_number", ipc4
),
ranked_ipc AS (            -- pick the most frequent IPC4 per patent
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
    ipc4  AS ipc4_code
FROM ranked_ipc
WHERE rn = 1          -- keep only the top (most frequent) IPC4 per patent
  AND cnt >= 10       -- ensure it appears at least 10 times
ORDER BY "publication_number";