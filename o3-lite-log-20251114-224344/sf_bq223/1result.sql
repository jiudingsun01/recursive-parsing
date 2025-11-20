/* 1.  Identify all publication numbers that have at least one assignee
       harmonised to “DENSO CORP” and that also have a valid (non-null, non-zero)
       filing date                                                     */
WITH denso_publications AS (
    SELECT DISTINCT
           p."publication_number"
    FROM   PATENTS.PATENTS.PUBLICATIONS p,
           LATERAL FLATTEN(input => p."assignee_harmonized") ah
    WHERE  UPPER(ah.value:"name"::string) = 'DENSO CORP'
      AND  p."filing_date" IS NOT NULL
      AND  p."filing_date" > 0
),

/* 2.  Find every publication that cites at least one of those
       DENSO-assigned publications.  From each citing publication
       extract
         • its assignee(s) (but drop any occurrence of “DENSO CORP”),
         • the first CPC code appearing in the CPC array (index = 0),
         • keep only citing publications with a valid filing date.     */
citing_publications AS (
    SELECT DISTINCT
           p."publication_number"                    AS citing_pub,
           ah.value:"name"::string                   AS citing_assignee,
           cp.value:"code"::string                   AS first_cpc_code
    FROM   PATENTS.PATENTS.PUBLICATIONS p
           /* explode citations */
           , LATERAL FLATTEN(input => p."citation")   ct
           /* explode assignees  */
           , LATERAL FLATTEN(input => p."assignee_harmonized") ah
           /* explode CPC array and keep the very first element        */
           , LATERAL FLATTEN(input => p."cpc")        cp
    WHERE  ct.value:"publication_number"::string IN (SELECT "publication_number"
                                                     FROM denso_publications)
      /* exclude DENSO CORP as citing assignee                         */
      AND  UPPER(ah.value:"name"::string) <> 'DENSO CORP'
      /* only publications with valid filing dates                     */
      AND  p."filing_date" IS NOT NULL
      AND  p."filing_date" > 0
      /* first CPC entry only                                          */
      AND  cp.index = 0
),

/* 3.  Aggregate by citing assignee and CPC subclass (first 4 chars).  */
agg AS (
    SELECT
        citing_assignee,
        SUBSTR(first_cpc_code, 1, 4) AS cpc_subclass,
        COUNT(*)                     AS citation_count
    FROM   citing_publications
    GROUP  BY citing_assignee, cpc_subclass
)

/* 4.  Join with CPC_DEFINITION to obtain the full subclass titles.    */
SELECT
    a.citing_assignee                             AS "CITING_ASSIGNEE",
    cd."titleFull"                                AS "CPC_SUBCLASS_TITLE",
    a.citation_count                              AS "CITATION_COUNT"
FROM   agg a
       LEFT JOIN PATENTS.PATENTS.CPC_DEFINITION cd
              ON cd."symbol" = a.cpc_subclass
ORDER BY
    a.citation_count DESC,
    a.citing_assignee,
    cd."titleFull";