WITH initial_101 AS (   -- 1) applications whose FIRST office action included a §101 rejection and zero allowed claims
    SELECT 
        "app_id"                                           AS appl_id ,
        MIN(TO_DATE("mail_dt",'YYYY-MM-DD'))               AS first_office_action_dt
    FROM PATENTS_USPTO.USPTO_OCE_OFFICE_ACTIONS.OFFICE_ACTIONS
    WHERE "rejection_101" = '1'
      AND "allowed_claims" = '0'
    GROUP BY "app_id"
),

pat_to_app AS (         -- 2) map granted patents to their application-ids
    SELECT 
        "pat_no"                                           AS pat_no ,
        MIN("appl_id")                                     AS appl_id
    FROM PATENTS_USPTO.USPTO_OCE_CLAIMS.PATENT_CLAIMS_STATS
    WHERE "pat_no" IS NOT NULL
    GROUP BY "pat_no"
),

claim_len AS (          -- 3) total words in all granted claims for each patent
    SELECT 
        "pat_no"                                           AS pat_no ,
        SUM(CAST("word_ct" AS INTEGER))                    AS total_claim_words
    FROM PATENTS_USPTO.USPTO_OCE_CLAIMS.PATENT_CLAIMS_STATS
    WHERE "pat_no" IS NOT NULL
    GROUP BY "pat_no"
),

us_grants AS (          -- 4) US grant publications issued 2010-2023
    SELECT 
        REGEXP_REPLACE("publication_number",'^US-([0-9]+)-.*$','\\1')   AS pat_no ,
        "publication_number"                                            AS publication_number ,
        "publication_date"                                               AS publication_date ,
        "grant_date"                                                     AS grant_date
    FROM PATENTS_USPTO.PATENTS.PUBLICATIONS
    WHERE "country_code" = 'US'
      AND "kind_code"   LIKE 'B%'        -- granted kinds (B1,B2,…)
      AND "grant_date" BETWEEN 20100101 AND 20231231
),

first_pub AS (          -- 5) earliest US publication per patent
    SELECT *
    FROM (
        SELECT 
            pat_no ,
            publication_number AS first_publication_number ,
            publication_date   AS first_publication_date ,
            grant_date ,
            ROW_NUMBER() OVER (PARTITION BY pat_no ORDER BY publication_date) AS rn
        FROM us_grants
    )
    WHERE rn = 1
),

combined AS (           -- 6) combine all filters and data
    SELECT
        fp.pat_no                                    AS patent_number ,
        fp.first_publication_number ,
        fp.first_publication_date ,
        cl.total_claim_words                         AS granted_claim_length ,
        fp.grant_date ,
        i.first_office_action_dt
    FROM first_pub        fp
    JOIN claim_len        cl  ON cl.pat_no  = fp.pat_no
    JOIN pat_to_app       pa  ON pa.pat_no  = fp.pat_no
    JOIN initial_101      i   ON i.appl_id  = pa.appl_id           -- ensure initial §101 rejection with 0 allowed claims
)

SELECT *
FROM   combined
ORDER  BY granted_claim_length DESC
LIMIT  5;