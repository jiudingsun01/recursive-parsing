WITH independent_claims AS (   -- all independent claims with a word count
    SELECT
        pcs."pat_no",
        pcs."claim_no",
        TO_NUMBER(pcs."word_ct")           AS "word_ct"
    FROM PATENTS_USPTO.USPTO_OCE_CLAIMS.PATENT_CLAIMS_STATS pcs
    WHERE pcs."ind_flg" = '1'
),

claims_with_publication AS (   -- map each patent number to its publication number
    SELECT
        ic."pat_no",
        ic."claim_no",
        ic."word_ct",
        m."publication_number"
    FROM independent_claims                AS ic
    JOIN PATENTS_USPTO.USPTO_OCE_CLAIMS.MATCH m
      ON ic."pat_no" = m."pat_no"
),

publication_data AS (          -- attach application numbers & publication dates
    SELECT
        cwp."pat_no",
        cwp."claim_no",
        cwp."word_ct",
        p."application_number",
        p."publication_number",
        p."publication_date",
        ROW_NUMBER() OVER (PARTITION BY p."application_number"
                           ORDER BY p."publication_date" ASC) AS rn
    FROM claims_with_publication       AS cwp
    JOIN PATENTS_USPTO.PATENTS.PUBLICATIONS p
      ON p."publication_number" = cwp."publication_number"
)

SELECT
    "publication_number",
    "application_number",
    "claim_no",
    "word_ct"  AS "word_count"
FROM publication_data
WHERE rn = 1                     -- keep only the earliest publication per application
ORDER BY "word_ct" DESC
LIMIT 100;