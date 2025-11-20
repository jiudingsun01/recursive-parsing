/*  Which assignees (excluding DENSO CORP itself) have cited patents assigned to DENSO CORP,
    and what are the titles of the primary CPC subclasses (first CPC code)
    associated with those citations?                                               */

WITH CITING_DATA AS (
    /* ---------------------------------------------------------
       1.  Take every patent that cites something, pull its
           first (primary) CPC code, and every assignee on it.
           Keep only patents with a valid (non-null / non-zero)
           filing date and assignees other than DENSO CORP.
    --------------------------------------------------------- */
    SELECT
        PC."publication_number"                             AS citing_pub,
        UPPER(TRIM(a.value:"name"::string))                 AS citing_assignee,
        SUBSTR(cp.value:"code"::string,1,4)                 AS subclass_code,   -- e.g. H04L
        c.value:"publication_number"::string                AS cited_pub
    FROM PATENTS.PATENTS.PUBLICATIONS  PC
         , LATERAL FLATTEN(input => PC."citation")          c       -- cited publications
         , LATERAL FLATTEN(input => PC."assignee_harmonized") a     -- assignees of the citing patent
         , LATERAL FLATTEN(input => PC."cpc")               cp      -- CPC codes of the citing patent
    WHERE PC."filing_date" IS NOT NULL
      AND PC."filing_date" > 0
      AND cp.value:"first"::boolean = TRUE                  -- primary CPC
      AND a.value:"name" IS NOT NULL
      AND UPPER(TRIM(a.value:"name"::string)) <> 'DENSO CORP'
),
CITING_TO_DENSO AS (
    /* ---------------------------------------------------------
       2.  Keep only those citation links that point to a patent
           whose assignee list contains DENSO CORP and whose
           filing date is valid.
    --------------------------------------------------------- */
    SELECT
        cd.citing_pub,
        cd.citing_assignee,
        cd.subclass_code
    FROM CITING_DATA cd
         JOIN PATENTS.PATENTS.PUBLICATIONS PD
              ON PD."publication_number" = cd.cited_pub
         ,    LATERAL FLATTEN(input => PD."assignee_harmonized") ad
    WHERE UPPER(TRIM(ad.value:"name"::string)) = 'DENSO CORP'
      AND PD."filing_date" IS NOT NULL
      AND PD."filing_date" > 0
)
SELECT
    ct.citing_assignee                          AS "CITING_ASSIGNEE",
    COALESCE(cpc_def."titleFull",'UNKNOWN')     AS "CPC_SUBCLASS_TITLE",
    COUNT(DISTINCT ct.citing_pub)               AS "CITATION_COUNT"
FROM CITING_TO_DENSO ct
     LEFT JOIN PATENTS.PATENTS.CPC_DEFINITION cpc_def
            ON cpc_def."symbol" = ct.subclass_code
GROUP BY
    ct.citing_assignee,
    COALESCE(cpc_def."titleFull",'UNKNOWN')
ORDER BY
    "CITATION_COUNT" DESC;