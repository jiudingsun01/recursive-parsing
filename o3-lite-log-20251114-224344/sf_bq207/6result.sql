/*  TOP-100 longest independent patent claims
    – from both PATENT_CLAIMS_STATS tables
    – earliest US publication for each application only          */

WITH independent_claims AS (      -- 1. independent-claim word counts
    SELECT
        TRIM(pc."appl_id")           AS appl_id,
        pc."pat_no"                  AS pat_no,
        pc."claim_no"                AS claim_no,
        TO_NUMBER(pc."word_ct")      AS word_ct
    FROM PATENTS_USPTO.USPTO_OCE_CLAIMS.PATENT_CLAIMS_STATS         pc
    WHERE pc."ind_flg" = '1'

    UNION ALL

    SELECT
        TRIM(pc."appl_id")           AS appl_id,
        pc."pat_no"                  AS pat_no,
        pc."claim_no"                AS claim_no,
        TO_NUMBER(pc."word_ct")      AS word_ct
    FROM PATENTS_USPTO.USPTO_OCE_CLAIMS.PATENT_CLAIMS_STATS_2014    pc
    WHERE pc."ind_flg" = '1'
),

appl_ids AS (                     -- 2. distinct application IDs to limit later joins
    SELECT DISTINCT appl_id
    FROM independent_claims
    WHERE appl_id IS NOT NULL
),

us_publications AS (              -- 3. US publications for the relevant application IDs
    SELECT
        p."publication_number",
        REGEXP_SUBSTR(p."application_number", '[0-9]+') AS appl_id,
        p."publication_date"
    FROM PATENTS_USPTO.PATENTS.PUBLICATIONS p
    WHERE p."country_code" = 'US'
      AND p."application_number" IS NOT NULL
      AND p."publication_date"     IS NOT NULL
      AND REGEXP_SUBSTR(p."application_number", '[0-9]+') IN (SELECT appl_id FROM appl_ids)
),

earliest_pub_per_app AS (         -- 4. keep only the earliest publication per application
    SELECT
        up."publication_number",
        up.appl_id,
        ROW_NUMBER() OVER (PARTITION BY up.appl_id
                           ORDER BY up."publication_date" ASC) AS rn
    FROM us_publications up
),

joined AS (                       -- 5. join claims with earliest publication
    SELECT
        ep."publication_number",
        ic.appl_id,
        ic.claim_no,
        ic.word_ct
    FROM independent_claims ic
    JOIN earliest_pub_per_app ep
          ON ic.appl_id = ep.appl_id
         AND ep.rn = 1              -- only the earliest pub for the application
)

SELECT
    j."publication_number"               AS "publication_number",
    j.appl_id                            AS "application_number",
    j.claim_no                           AS "claim_number",
    j.word_ct                            AS "word_count"
FROM joined j
ORDER BY j.word_ct DESC
LIMIT 100;