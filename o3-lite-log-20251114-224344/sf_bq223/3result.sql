/* 1)  Identify all publications assigned to DENSO CORP that have a valid filing date           */
/* 2)  Find every publication that cites any of those DENSO publications (forward citations)   */
/* 3)  For each citing publication                                                            */
/*         – extract every assignee (harmonised)                                              */
/*         – keep only assignees ≠ DENSO CORP                                                 */
/*         – take the first CPC code (index = 0)                                              */
/* 4)  Join that first-CPC code to CPC_DEFINITION to retrieve the full subclass title          */
/* 5)  Count citations by (citing-assignee × CPC subclass title)                               */

WITH denso_pubs AS (          /* DENSO-assigned publications having a valid filing date */
    SELECT DISTINCT 
           p."publication_number"
    FROM   PATENTS.PATENTS.PUBLICATIONS AS p,
           LATERAL FLATTEN(input => p."assignee_harmonized") AS ah
    WHERE  UPPER(ah.value:"name"::string) = 'DENSO CORP'
      AND  p."filing_date" IS NOT NULL 
      AND  p."filing_date" > 0
),

citing_pairs AS (             /* All (citing → cited) pairs that reference a DENSO patent */
    SELECT DISTINCT
           cp."publication_number"                       AS citing_pub,
           cit.value:"publication_number"::string        AS cited_pub
    FROM   PATENTS.PATENTS.PUBLICATIONS AS cp,
           LATERAL FLATTEN(input => cp."citation") AS cit
    WHERE  cit.value:"publication_number" IS NOT NULL
),

citing_to_denso AS (          /* Keep only those pairs where the cited patent is DENSO’s */
    SELECT DISTINCT
           citing_pub
    FROM   citing_pairs AS c
           JOIN denso_pubs AS d
             ON c.cited_pub = d."publication_number"
),

citing_details AS (           /* Pull assignee + first CPC for each citing publication    */
    SELECT DISTINCT
           cp."publication_number",
           ass.value:"name"::string          AS citing_assignee,
           cpc_first.value:"code"::string    AS first_cpc_code
    FROM   PATENTS.PATENTS.PUBLICATIONS AS cp
           JOIN citing_to_denso AS cd
             ON cp."publication_number" = cd.citing_pub
           , LATERAL FLATTEN(input => cp."assignee_harmonized") AS ass
           , LATERAL FLATTEN(input => cp."cpc")                 AS cpc_first
    WHERE  cpc_first.index = 0                                   -- first CPC element only
      AND  UPPER(ass.value:"name"::string) <> 'DENSO CORP'       -- exclude self-citations
),

cpc_titles AS (               /* CPC code ➜ full subclass title                              */
    SELECT
           "symbol"     AS cpc_code,
           "titleFull"  AS cpc_title
    FROM   PATENTS.PATENTS.CPC_DEFINITION
)

SELECT
       cd.citing_assignee              AS "CITING_ASSIGNEE",
       COALESCE(ct.cpc_title,'N/A')    AS "CPC_SUBCLASS_TITLE",
       COUNT(*)                        AS "CITATION_COUNT"
FROM   citing_details AS cd
       LEFT JOIN cpc_titles AS ct
         ON ct.cpc_code = cd.first_cpc_code
GROUP BY
       cd.citing_assignee,
       ct.cpc_title
ORDER BY
       "CITATION_COUNT" DESC;