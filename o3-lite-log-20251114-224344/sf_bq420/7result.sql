WITH first_actions AS (   /* first OA with §101 rejection & zero allowed claims */
    SELECT  oa."app_id"                                            AS APP_ID,
            TO_DATE(oa."mail_dt",'YYYY-MM-DD')                     AS FIRST_OFFICE_ACTION_DATE
    FROM   (
              SELECT  oa.*,
                      ROW_NUMBER() OVER (PARTITION BY oa."app_id"
                                          ORDER BY TO_DATE(oa."mail_dt",'YYYY-MM-DD')) AS RN
              FROM    PATENTS_USPTO.USPTO_OCE_OFFICE_ACTIONS."OFFICE_ACTIONS" oa
              WHERE   oa."mail_dt" IS NOT NULL
           ) oa
    WHERE  RN = 1
      AND  oa."rejection_101" = '1'
      AND  oa."allowed_claims" = '0'
),
claim_len AS (            /* claim word count for granted patents */
    SELECT  pds."appl_id"                                       AS APP_ID,
            pds."pat_no"                                        AS PAT_NO,
            TRY_TO_NUMBER(pds."pat_wrd_ct")                     AS CLAIM_WORD_COUNT
    FROM    PATENTS_USPTO.USPTO_OCE_CLAIMS."PATENT_DOCUMENT_STATS" pds
    WHERE   pds."pat_wrd_ct" IS NOT NULL
),
us_grants AS (            /* US grants 2010-2023 */
    SELECT  pub."publication_number"                            AS PUBLICATION_NUMBER,
            pub."family_id"                                     AS FAMILY_ID,
            pub."grant_date"                                    AS GRANT_DATE,
            SPLIT_PART(pub."publication_number",'-',2)          AS PAT_NO
    FROM    PATENTS_USPTO.PATENTS."PUBLICATIONS" pub
    WHERE   pub."country_code" = 'US'
      AND   pub."kind_code" ILIKE 'B%'            -- granted kinds
      AND   pub."grant_date" BETWEEN 20100101 AND 20231231
),
first_pub AS (            /* earliest US pre-grant publication per family */
    SELECT  fp.FAMILY_ID,
            fp.PUBLICATION_NUMBER       AS FIRST_PUBLICATION_NUMBER,
            fp.PUBLICATION_DATE         AS FIRST_PUBLICATION_DATE
    FROM   (
            SELECT  pub."family_id"            AS FAMILY_ID,
                    pub."publication_number"   AS PUBLICATION_NUMBER,
                    pub."publication_date"     AS PUBLICATION_DATE,
                    ROW_NUMBER() OVER (PARTITION BY pub."family_id"
                                       ORDER BY pub."publication_date", pub."publication_number") AS RN
            FROM    PATENTS_USPTO.PATENTS."PUBLICATIONS" pub
            WHERE   pub."country_code" = 'US'
              AND   pub."kind_code"   ILIKE 'A%'   -- application pubs
          ) fp
    WHERE  fp.RN = 1
)
SELECT      cl.PAT_NO                                        AS PATENT_NUMBER,
            fp.FIRST_PUBLICATION_NUMBER,
            TO_DATE(fp.FIRST_PUBLICATION_DATE::STRING,'YYYYMMDD') AS FIRST_PUBLICATION_DATE,
            cl.CLAIM_WORD_COUNT,
            TO_DATE(g.GRANT_DATE::STRING,'YYYYMMDD')             AS GRANT_DATE,
            fa.FIRST_OFFICE_ACTION_DATE
FROM        first_actions  fa
JOIN        claim_len      cl  ON cl.APP_ID = fa.APP_ID
JOIN        us_grants      g   ON g.PAT_NO  = cl.PAT_NO
LEFT JOIN   first_pub      fp  ON fp.FAMILY_ID = g.FAMILY_ID
ORDER BY    cl.CLAIM_WORD_COUNT DESC
LIMIT 5;