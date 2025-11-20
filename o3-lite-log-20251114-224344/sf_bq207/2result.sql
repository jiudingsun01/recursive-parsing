WITH independent_claims AS (  -- all independent claims with word counts
    SELECT 
        c."appl_id",
        c."pat_no",
        c."claim_no",
        TRY_CAST(c."word_ct" AS NUMBER)           AS word_ct
    FROM PATENTS_USPTO.USPTO_OCE_CLAIMS.PATENT_CLAIMS_STATS        AS c
    WHERE c."ind_flg" = '1'                          -- keep only independent claims
),

claims_with_pub AS (        -- add publication_number by matching on patent number
    SELECT 
        ic.*,
        m."publication_number"
    FROM independent_claims                                  AS ic
    JOIN PATENTS_USPTO.USPTO_OCE_CLAIMS.MATCH                AS m
          ON ic."pat_no" = m."pat_no"
    WHERE m."publication_number" IS NOT NULL
),

earliest_pub_per_app AS (  -- find the earliest publication for every application
    SELECT
        p."publication_number",
        REGEXP_SUBSTR(p."application_number", '[0-9]+')      AS appl_id,
        p."publication_date",
        ROW_NUMBER() OVER (PARTITION BY REGEXP_SUBSTR(p."application_number", '[0-9]+') 
                           ORDER BY p."publication_date" ASC) AS rn
    FROM PATENTS_USPTO.PATENTS.PUBLICATIONS  AS p
    WHERE p."application_number" IS NOT NULL
)

SELECT
    cwp."publication_number",
    cwp."appl_id"          AS "application_number",
    cwp."claim_no",
    cwp.word_ct
FROM claims_with_pub              AS cwp
JOIN earliest_pub_per_app         AS e
      ON cwp."publication_number" = e."publication_number"
     AND e.rn = 1                  -- keep only earliest pub per application
ORDER BY cwp.word_ct DESC          -- highest word count first
LIMIT 100;