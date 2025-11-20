WITH first_office_action AS (   /* STEP 1: first OA with §101 rejection and 0 allowed claims */
    SELECT
        "app_id"                                              AS APP_ID,
        TO_DATE("mail_dt")                                    AS FIRST_OA_DATE,
        ROW_NUMBER() OVER (PARTITION BY "app_id" ORDER BY "mail_dt") AS RN
    FROM PATENTS_USPTO.USPTO_OCE_OFFICE_ACTIONS."OFFICE_ACTIONS"
    WHERE "rejection_101" = '1'
      AND "allowed_claims" = '0'
), first_oa_only AS (
    SELECT APP_ID, FIRST_OA_DATE
    FROM first_office_action
    WHERE RN = 1
), patent_stats AS (          /* STEP 2: granted-claim word counts */
    SELECT
        "appl_id"                       AS APP_ID,
        "pat_no"                        AS PAT_NO,
        TO_NUMBER("pat_wrd_ct")         AS GRANTED_CLAIM_WORD_COUNT
    FROM PATENTS_USPTO.USPTO_OCE_CLAIMS."PATENT_DOCUMENT_STATS"
), oa_patents AS (            /* STEP 3: applications that have both OA and granted patent */
    SELECT
        o.APP_ID,
        o.FIRST_OA_DATE,
        p.PAT_NO,
        p.GRANTED_CLAIM_WORD_COUNT
    FROM first_oa_only o
    JOIN patent_stats p
          ON p.APP_ID = o.APP_ID
), us_pubs AS (               /* STEP 4: all US publications */
    SELECT
        "publication_number",
        "publication_date",
        "grant_date",
        SPLIT_PART("publication_number", '-', 2) AS PAT_NO,
        "kind_code"
    FROM PATENTS_USPTO.PATENTS."PUBLICATIONS"
    WHERE "country_code" = 'US'
), first_pub AS (             /* STEP 5: first publication per patent */
    SELECT
        PAT_NO,
        "publication_number"  AS FIRST_PUBLICATION_NUMBER,
        "publication_date"    AS FIRST_PUBLICATION_DATE
    FROM (
        SELECT
            PAT_NO,
            "publication_number",
            "publication_date",
            ROW_NUMBER() OVER (PARTITION BY PAT_NO ORDER BY "publication_date") AS RN
        FROM us_pubs
    )
    WHERE RN = 1
), grant_info AS (            /* STEP 6: ensure grant between 2010-2023 */
    SELECT
        PAT_NO,
        MIN("grant_date") AS GRANT_DATE
    FROM us_pubs
    WHERE "kind_code" LIKE 'B%'                /* grant docs */
      AND "grant_date" BETWEEN 20100101 AND 20231231
    GROUP BY PAT_NO
), combined AS (              /* STEP 7: merge datasets */
    SELECT
        op.PAT_NO,
        fp.FIRST_PUBLICATION_NUMBER,
        fp.FIRST_PUBLICATION_DATE,
        op.GRANTED_CLAIM_WORD_COUNT,
        gi.GRANT_DATE
    FROM oa_patents  op
    JOIN first_pub   fp ON fp.PAT_NO = op.PAT_NO
    JOIN grant_info  gi ON gi.PAT_NO = op.PAT_NO
)
SELECT
    PAT_NO                         AS PATENT_NUMBER,
    FIRST_PUBLICATION_NUMBER,
    FIRST_PUBLICATION_DATE,
    GRANTED_CLAIM_WORD_COUNT,
    GRANT_DATE
FROM combined
ORDER BY GRANTED_CLAIM_WORD_COUNT DESC
LIMIT 5;