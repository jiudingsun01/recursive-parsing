WITH denso_pubs AS (   -- Patents assigned to DENSO CORP (targets of the citations)
    SELECT DISTINCT
           "publication_number"
    FROM   "PATENTS"."PATENTS"."PUBLICATIONS",
           LATERAL FLATTEN(input => "assignee_harmonized") AS ah
    WHERE  UPPER(ah.value:"name"::string) = 'DENSO CORP'
      AND  "filing_date" IS NOT NULL          -- keep only patents with valid filing dates
      AND  "filing_date" > 0
),

citing_events AS (     -- All publication numbers citing a DENSO-assigned patent
    SELECT DISTINCT
           citer."publication_number"                     AS citing_pub,
           cited.value:"publication_number"::string       AS cited_pub
    FROM   "PATENTS"."PATENTS"."PUBLICATIONS"  AS citer,
           LATERAL FLATTEN(input => citer."citation") AS cited
           INNER JOIN denso_pubs d
             ON d."publication_number" = cited.value:"publication_number"::string
    WHERE  cited.value:"publication_number" IS NOT NULL
),

citing_details AS (    -- Extract citing-side assignee (excluding DENSO) and its first CPC code
    SELECT
           ce.citing_pub,
           ah.value:"name"::string                        AS citing_assignee,
           cf.value:"code"::string                       AS cpc_code_full
    FROM   citing_events               ce
           INNER JOIN "PATENTS"."PATENTS"."PUBLICATIONS" cp
             ON cp."publication_number" = ce.citing_pub
           , LATERAL FLATTEN(input => cp."assignee_harmonized") AS ah
           , LATERAL FLATTEN(input => cp."cpc")                 AS cf   -- first CPC only
    WHERE  cf.index = 0
      AND  ah.value:"name" IS NOT NULL
      AND  UPPER(ah.value:"name"::string) <> 'DENSO CORP'       -- exclude self-citations
)

SELECT
       cd.citing_assignee                    AS "CITING_ASSIGNEE",
       cdef."titleFull"                      AS "CPC_SUBCLASS_TITLE",
       COUNT(DISTINCT cd.citing_pub)         AS "CITATION_COUNT"
FROM   citing_details cd
       LEFT JOIN "PATENTS"."PATENTS"."CPC_DEFINITION" cdef
         ON cdef."symbol" = LEFT(cd.cpc_code_full, 4)           -- subclass = first 4 chars
GROUP  BY
       cd.citing_assignee,
       cdef."titleFull"
ORDER BY
       "CITATION_COUNT" DESC,
       "CITING_ASSIGNEE";