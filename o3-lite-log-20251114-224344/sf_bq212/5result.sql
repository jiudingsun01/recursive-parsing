WITH filtered_pubs AS (
    -- 1.  Select U.S. utility patents (kind_code = 'B2') granted between 1 Jun 2022 and 30 Sep 2022
    SELECT
        "publication_number",
        "ipc"
    FROM PATENTS.PATENTS.PUBLICATIONS
    WHERE "country_code" = 'US'
      AND "kind_code"   = 'B2'
      AND "grant_date" BETWEEN 20220601 AND 20220930
),

ipc_flat AS (
    -- 2.  Expand IPC array and keep only the first 4-digit IPC code
    SELECT
        fp."publication_number",
        SUBSTR(ipc_item.value:"code"::string, 1, 4) AS "ipc4"
    FROM filtered_pubs fp,
         LATERAL FLATTEN(INPUT => fp."ipc") AS ipc_item
    WHERE ipc_item.value:"code" IS NOT NULL
),

ipc_counts AS (
    -- 3.  Count how many times each IPC4 occurs within each patent
    SELECT
        "publication_number",
        "ipc4",
        COUNT(*) AS cnt_within_patent
    FROM ipc_flat
    GROUP BY
        "publication_number",
        "ipc4"
),

ranked_ipc AS (
    -- 4.  For every patent, keep the IPC4 with the highest frequency (break ties alphabetically)
    SELECT
        ic.*,
        ROW_NUMBER() OVER (PARTITION BY "publication_number"
                           ORDER BY cnt_within_patent DESC, "ipc4") AS rn
    FROM ipc_counts ic
)

-- 5.  Return patents whose most-frequent IPC4 appears at least 10 times within that patent
SELECT
    "publication_number",
    "ipc4"
FROM ranked_ipc
WHERE rn = 1
  AND cnt_within_patent >= 10
ORDER BY "publication_number";