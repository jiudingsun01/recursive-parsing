WITH INDEPENDENT_CLAIMS AS (               /* all independent claims              */
    SELECT
        "pat_no",
        "claim_no",
        TO_NUMBER("word_ct") AS word_ct
    FROM PATENTS_USPTO.USPTO_OCE_CLAIMS.PATENT_CLAIMS_STATS
    WHERE "ind_flg" = '1'
      AND "word_ct" IS NOT NULL
),
TOP_CLAIMS AS (                            /* reduce data volume for faster join   */
    SELECT *
    FROM INDEPENDENT_CLAIMS
    ORDER BY word_ct DESC
    LIMIT 2000                              /* keeps far more than 100 to allow de-dup */
),
CLAIMS_WITH_PUB AS (                       /* attach publication numbers           */
    SELECT
        tc."pat_no",
        tc."claim_no",
        tc.word_ct,
        m."publication_number"
    FROM TOP_CLAIMS tc
    INNER JOIN PATENTS_USPTO.USPTO_OCE_CLAIMS.MATCH m
           ON tc."pat_no" = m."pat_no"
    WHERE m."publication_number" IS NOT NULL
),
EARLIEST_PUB_PER_APP AS (                  /* keep earliest pub per application    */
    SELECT
        cwp."publication_number",
        p."application_number",
        cwp."claim_no",
        cwp.word_ct,
        ROW_NUMBER() OVER (PARTITION BY p."application_number"
                           ORDER BY p."publication_date" ASC NULLS LAST) AS rn
    FROM CLAIMS_WITH_PUB cwp
    INNER JOIN PATENTS.PATENTS.PUBLICATIONS p
           ON p."publication_number" = cwp."publication_number"
          AND p."application_number" IS NOT NULL
)
SELECT
    "publication_number",
    "application_number",
    "claim_no",
    word_ct AS "word_ct"
FROM EARLIEST_PUB_PER_APP
WHERE rn = 1
ORDER BY word_ct DESC
LIMIT 100;