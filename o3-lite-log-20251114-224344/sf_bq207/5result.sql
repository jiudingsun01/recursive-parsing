WITH independent_claims AS (   /* 1. collect independent-claim stats from both stats tables */
    SELECT
        TRY_TO_NUMBER("word_ct")           AS word_ct,
        "claim_no"      AS claim_no,
        "appl_id"       AS appl_id,
        "pat_no"        AS pat_no
    FROM PATENTS_USPTO.USPTO_OCE_CLAIMS.PATENT_CLAIMS_STATS
    WHERE "ind_flg" = '1'
      AND "appl_id" IS NOT NULL
      AND "pat_no"  IS NOT NULL

    UNION ALL

    SELECT
        TRY_TO_NUMBER("word_ct")           AS word_ct,
        "claim_no"      AS claim_no,
        "appl_id"       AS appl_id,
        "pat_no"        AS pat_no
    FROM PATENTS_USPTO.USPTO_OCE_CLAIMS.PATENT_CLAIMS_STATS_2014
    WHERE "ind_flg" = '1'
      AND "appl_id" IS NOT NULL
      AND "pat_no"  IS NOT NULL
),

claims_with_pub AS (           /* 2. match each patent to its publication number */
    SELECT
        ic.word_ct,
        ic.claim_no,
        ic.appl_id,
        ic.pat_no,
        m."publication_number"
    FROM independent_claims                                   ic
    JOIN PATENTS_USPTO.USPTO_OCE_CLAIMS.MATCH                 m
          ON m."pat_no" = ic.pat_no
),

pub_with_dates AS (            /* 3. add publication meta-data */
    SELECT
        cwp.word_ct,
        cwp.claim_no,
        cwp.appl_id,
        p."application_number",
        p."publication_number",
        p."publication_date"
    FROM claims_with_pub                                       cwp
    JOIN PATENTS_USPTO.PATENTS.PUBLICATIONS                    p
          ON p."publication_number" = cwp."publication_number"
),

earliest_pub_per_app AS (      /* 4. retain earliest publication per application */
    SELECT
        *,
        ROW_NUMBER() OVER (PARTITION BY "application_number"
                           ORDER BY "publication_date" ASC)   AS rn
    FROM pub_with_dates
)

SELECT
    "publication_number",
    "application_number",
    claim_no,
    word_ct
FROM earliest_pub_per_app
WHERE rn = 1                        /* earliest publication for each application */
ORDER BY word_ct DESC NULLS LAST
LIMIT 100;                          /* top-100 by word count */