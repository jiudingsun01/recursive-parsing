/*-----------------------------------------------------------
   Which assignees (excluding DENSO CORP) have cited patents
   assigned to DENSO CORP, and what are the titles of the
   primary CPC subclasses associated with those citations?
-----------------------------------------------------------*/
WITH denso_pubs AS (   /* 1.  All publications assigned to DENSO CORP */
    SELECT DISTINCT  p."publication_number"
    FROM PATENTS.PATENTS.PUBLICATIONS p,
         LATERAL FLATTEN ( INPUT => p."assignee_harmonized") ah
    WHERE UPPER(ah.value:"name"::string) = 'DENSO CORP'
),

citing_raw AS (        /* 2.  All publications that cite any Denso pub  */
    SELECT
           p."publication_number"         AS citing_pub,
           ass.value:"name"::string       AS citing_assignee,
           p."cpc"                        AS cpc_array      -- keep whole array for later
    FROM PATENTS.PATENTS.PUBLICATIONS p
         ,LATERAL FLATTEN ( INPUT => p."citation") ct
         ,LATERAL FLATTEN ( INPUT => p."assignee_harmonized") ass
    WHERE ct.value:"publication_number"::string IN ( SELECT "publication_number" FROM denso_pubs )
      AND p."filing_date" IS NOT NULL
      AND p."filing_date" > 0
      AND UPPER(ass.value:"name"::string) <> 'DENSO CORP'        -- exclude self-citations
),

primary_cpc AS (       /* 3.  Derive the *primary* CPC code for each citing record */
    SELECT
           cr.citing_pub,
           cr.citing_assignee,
           cp.value:"code"::string  AS cpc_code,
           ROW_NUMBER() OVER (PARTITION BY cr.citing_pub, cr.citing_assignee
                              ORDER BY
                                   CASE WHEN cp.value:"first"::boolean = TRUE THEN 0 ELSE 1 END,
                                   cp.index)                       AS rn
    FROM citing_raw cr,
         LATERAL FLATTEN ( INPUT => cr.cpc_array) cp
)

SELECT
       pc.citing_assignee                         AS "CITING_ASSIGNEE",
       cd."titleFull"                             AS "CPC_SUBCLASS_TITLE",
       COUNT(*)                                   AS "CITATION_COUNT"
FROM primary_cpc pc
JOIN PATENTS.PATENTS.CPC_DEFINITION cd
     ON cd."symbol" = pc.cpc_code
WHERE pc.rn = 1                                   -- keep only one (primary) CPC per citing pub
GROUP BY pc.citing_assignee,
         cd."titleFull"
ORDER BY "CITATION_COUNT" DESC;