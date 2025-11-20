/*  Top-5 U.S. patents (granted 2010-2023) that received a first
    Office Action with a §101 rejection and zero allowed claims,
    ranked by total words in their granted claims                  */

WITH first_actions AS (   -- earliest OA per application with 101 rejection & 0 allowed claims
    SELECT
        oa."app_id",
        MIN( TO_DATE(oa."mail_dt") ) AS first_oa_date
    FROM PATENTS_USPTO.USPTO_OCE_OFFICE_ACTIONS."OFFICE_ACTIONS" oa
    WHERE oa."rejection_101" = '1'
      AND oa."allowed_claims" = '0'
      AND oa."mail_dt" IS NOT NULL
    GROUP BY oa."app_id"
),

claim_lengths AS (        -- sum of words in all granted claims
    SELECT
        pcs."appl_id"              AS app_id,
        pcs."pat_no",
        SUM( TRY_TO_NUMBER(pcs."word_ct") ) AS claim_word_cnt
    FROM PATENTS_USPTO.USPTO_OCE_CLAIMS."PATENT_CLAIMS_STATS" pcs
    GROUP BY pcs."appl_id", pcs."pat_no"
),

eligible AS (             -- link OA data with claim lengths
    SELECT
        fa.first_oa_date,
        cl.*
    FROM first_actions fa
    JOIN claim_lengths cl
          ON cl.app_id = fa."app_id"
),

grants AS (               -- keep U.S. grants issued 2010-2023
    SELECT
        e.*,
        gpub."publication_number"      AS grant_pub_no,
        gpub."grant_date",
        gpub."family_id"
    FROM eligible            e
    JOIN PATENTS_USPTO.PATENTS."PUBLICATIONS" gpub
          ON  gpub."publication_number" = 'US-' || e."pat_no" || '-B2'
         OR  gpub."publication_number" = 'US-' || e."pat_no" || '-B1'
    WHERE gpub."country_code" = 'US'
      AND gpub."grant_date" BETWEEN 20100101 AND 20231231
      AND gpub."grant_date" IS NOT NULL
),

first_family_pub AS (     -- earliest US publication in the same family
    SELECT
        g.*,
        fp."publication_number"  AS first_publication_number,
        fp."publication_date"    AS first_publication_date
    FROM grants g
    JOIN (
        SELECT
            p."family_id",
            p."publication_number",
            p."publication_date",
            ROW_NUMBER() OVER (PARTITION BY p."family_id" ORDER BY p."publication_date") AS rn
        FROM PATENTS_USPTO.PATENTS."PUBLICATIONS" p
        WHERE p."country_code" = 'US'
    ) fp
      ON fp."family_id" = g."family_id" AND fp.rn = 1
)

SELECT
    "pat_no"                    AS "PatentNumber",
    first_publication_number    AS "FirstPublicationNumber",
    first_publication_date      AS "FirstPublicationDate",
    claim_word_cnt              AS "ClaimWordCount",
    "grant_date"                AS "GrantDate",
    first_oa_date               AS "FirstOfficeActionDate"
FROM first_family_pub
ORDER BY claim_word_cnt DESC
LIMIT 5;