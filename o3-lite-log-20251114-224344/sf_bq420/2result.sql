/*  Top-5 U.S. patents (2010-2023 grants) whose FIRST office-action contained a §101 rejection
    with ZERO allowed claims, ranked by total granted-claim word-count
*/
WITH first_oa AS (                       -- 1. first office-action date per application
    SELECT  "app_id",
            MIN(TO_DATE("mail_dt")) AS first_mail_dt
    FROM    PATENTS_USPTO.USPTO_OCE_OFFICE_ACTIONS.OFFICE_ACTIONS
    GROUP BY "app_id"
),
selected_oa AS (                         -- 2. row corresponding to that first office-action
    SELECT  oa."app_id",
            oa."rejection_101",
            oa."allowed_claims",
            fo.first_mail_dt
    FROM    PATENTS_USPTO.USPTO_OCE_OFFICE_ACTIONS.OFFICE_ACTIONS  oa
    JOIN    first_oa fo
          ON oa."app_id" = fo."app_id"
         AND TO_DATE(oa."mail_dt") = fo.first_mail_dt
),
target_apps AS (                         -- 3. apps with §101 rejection and no allowed claims
    SELECT DISTINCT "app_id"
    FROM   selected_oa
    WHERE  "rejection_101" = '1'
      AND  "allowed_claims" = '0'
),
pat_claim_len AS (                       -- 4. total word count of granted + dependent claims
    SELECT  CAST("appl_id" AS TEXT) AS "app_id",
            "pat_no",
            COALESCE(TO_NUMBER("pat_wrd_ct"),0) + COALESCE(TO_NUMBER("pat_dep_wrd_ct"),0) 
              AS claim_length
    FROM    PATENTS_USPTO.USPTO_OCE_CLAIMS.PATENT_DOCUMENT_STATS
    WHERE   "pat_no" IS NOT NULL
),
grant_pubs AS (                          -- 5. U.S. grants (2010-2023)
    SELECT  "publication_number",
            "grant_date",
            "application_number"
    FROM    PATENTS_USPTO.PATENTS.PUBLICATIONS
    WHERE   "country_code" = 'US'
      AND   "kind_code"  LIKE 'B%'               -- granted patents
      AND   "grant_date" BETWEEN 20100101 AND 20231231
),
first_app_pubs AS (                      -- 6. first U.S. application publication per app
    SELECT  "application_number",
            "publication_number"                       AS first_pub_number,
            "publication_date"                         AS first_pub_date,
            REGEXP_SUBSTR("application_number",
                          'US-([0-9]+)',1,1,'e',1)     AS app_digits,
            ROW_NUMBER() OVER (PARTITION BY "application_number"
                               ORDER BY "publication_date") AS rn
    FROM    PATENTS_USPTO.PATENTS.PUBLICATIONS
    WHERE   "country_code" = 'US'
      AND   "kind_code" LIKE 'A%'                      -- application publications
),
first_pubs AS (
    SELECT  app_digits,
            first_pub_number,
            first_pub_date
    FROM    first_app_pubs
    WHERE   rn = 1
)
SELECT  pc."pat_no"                              AS patent_number,
        fp.first_pub_number                      AS first_publication_number,
        fp.first_pub_date                        AS first_publication_date,
        pc.claim_length                          AS granted_claim_word_count,
        gp."grant_date"                          AS grant_date
FROM        target_apps      ta
JOIN        pat_claim_len    pc  ON pc."app_id" = ta."app_id"
JOIN        grant_pubs       gp  ON gp."publication_number" LIKE CONCAT('US-', pc."pat_no", '%')
LEFT JOIN   first_pubs       fp  ON fp.app_digits = ta."app_id"
ORDER BY    pc.claim_length DESC
LIMIT 5;