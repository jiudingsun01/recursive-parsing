WITH denso_patents AS (   -- 1) all publications assigned to DENSO CORP having a (non-null) filing date
    SELECT DISTINCT
           P."publication_number"
    FROM   PATENTS.PATENTS.PUBLICATIONS P,
           LATERAL FLATTEN(input => P."assignee_harmonized") A
    WHERE  P."filing_date" IS NOT NULL
      AND  P."filing_date" > 0
      AND  UPPER(A.value:"name"::STRING) = 'DENSO CORP'
), --------------------------------------------------------------------
citing_docs AS (          -- 2) publications that cite one (or more) DENSO patents
    SELECT DISTINCT
           P."publication_number"                                   AS citing_pub,
           TRIM(UPPER(A2.value:"name"::STRING))                     AS citing_assignee,
           LEFT(CPC.value:"code"::STRING, 4)                        AS cpc_subclass
    FROM   PATENTS.PATENTS.PUBLICATIONS P
           , LATERAL FLATTEN(input => P."citation")        C        -- cited items
           , LATERAL FLATTEN(input => P."assignee_harmonized") A2   -- citing assignees
           , LATERAL FLATTEN(input => P."cpc")             CPC      -- CPC codes of citing doc
    WHERE  P."filing_date" IS NOT NULL
      AND  P."filing_date" > 0
      AND  C.value:"publication_number"::STRING IN (SELECT "publication_number" FROM denso_patents)
      AND  TRIM(UPPER(A2.value:"name"::STRING)) <> 'DENSO CORP'     -- exclude self-citations
      AND  CPC.value:"first"::BOOLEAN = TRUE                        -- keep only primary CPC code
) --------------------------------------------------------------------
SELECT
       citing_assignee                                            AS "CITING_ASSIGNEE",
       CD."titleFull"                                             AS "PRIMARY_CPC_SUBCLASS_TITLE",
       COUNT(DISTINCT citing_pub)                                 AS "CITATION_COUNT"
FROM   citing_docs  CDOC
       JOIN PATENTS.PATENTS.CPC_DEFINITION CD
         ON CD."symbol" = CDOC.cpc_subclass
GROUP BY
       citing_assignee,
       CD."titleFull"
ORDER BY
       "CITATION_COUNT" DESC;