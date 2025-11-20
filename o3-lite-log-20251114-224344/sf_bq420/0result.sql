WITH first_action AS (          /* earliest office-action per application */
    SELECT 
        oa."app_id",
        MIN(TO_DATE(oa."mail_dt")) AS first_office_action_date
    FROM PATENTS_USPTO.USPTO_OCE_OFFICE_ACTIONS."OFFICE_ACTIONS" oa
    GROUP BY oa."app_id"
), 

initial_101_reject AS (         /* first action must contain §101 rejection and zero allowed claims */
    SELECT 
        oa."app_id",
        fa.first_office_action_date
    FROM PATENTS_USPTO.USPTO_OCE_OFFICE_ACTIONS."OFFICE_ACTIONS" oa
    JOIN first_action fa
      ON oa."app_id" = fa."app_id"
     AND TO_DATE(oa."mail_dt") = fa.first_office_action_date
    WHERE oa."rejection_101" = '1'
      AND oa."allowed_claims" = '0'
),    

claim_lengths AS (              /* total words in granted claims */
    SELECT  
        pcs."appl_id"                          AS app_id,
        pcs."pat_no",
        SUM(TO_NUMBER(pcs."word_ct"))          AS granted_claim_word_ct
    FROM PATENTS_USPTO.USPTO_OCE_CLAIMS."PATENT_CLAIMS_STATS" pcs
    GROUP BY pcs."appl_id", pcs."pat_no"
),

us_grants_2010_2023 AS (        /* U.S. grants (kind B*) within 2010-2023 */
    SELECT  
        pub."publication_number"                          AS grant_publication_number,
        pub."publication_date"                            AS grant_date,
        SPLIT_PART(pub."publication_number", '-', 2)      AS pat_no,
        REGEXP_REPLACE(pub."application_number", '[^0-9]', '') AS appl_id_digits
    FROM PATENTS_USPTO.PATENTS."PUBLICATIONS" pub
    WHERE pub."country_code" = 'US'
      AND pub."kind_code" ILIKE 'B%' 
      AND pub."publication_date" BETWEEN 20100101 AND 20231231
),

first_us_publication AS (       /* earliest U.S. publication per application */
    SELECT *
    FROM (
        SELECT  
            REGEXP_REPLACE(p."application_number", '[^0-9]', '') AS appl_id_digits,
            p."publication_number"  AS first_publication_number,
            p."publication_date"    AS first_publication_date,
            ROW_NUMBER() OVER (PARTITION BY REGEXP_REPLACE(p."application_number", '[^0-9]', '') 
                               ORDER BY p."publication_date") AS rn
        FROM PATENTS_USPTO.PATENTS."PUBLICATIONS" p
        WHERE p."country_code" = 'US'
    )
    WHERE rn = 1
)

SELECT
    g.pat_no                                            AS patent_number,
    fp.first_publication_number,
    fp.first_publication_date,
    cl.granted_claim_word_ct                            AS granted_claim_word_count,
    g.grant_date,
    ir.first_office_action_date
FROM initial_101_reject      ir
JOIN claim_lengths           cl  ON cl.app_id = ir."app_id"
JOIN us_grants_2010_2023     g   ON g.pat_no = cl."pat_no"
LEFT JOIN first_us_publication fp ON fp.appl_id_digits = g.appl_id_digits
ORDER BY cl.granted_claim_word_ct DESC
LIMIT 5;