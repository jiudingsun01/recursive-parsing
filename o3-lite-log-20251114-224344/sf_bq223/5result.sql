/*--------------------------------------------------------------------
  Which assignees (excluding DENSO CORP) have cited patents assigned to
  DENSO CORP, and what are the titles of the primary CPC subclasses
  associated with those citing patents?

  Output:
    - CITING_ASSIGNEE       : Name of the assignee that cites a DENSO patent
    - CPC_SUBCLASS_TITLE    : Full title of the CPC subclass (first 4-digit code)
    - CITATION_COUNT        : Number of citation events
--------------------------------------------------------------------*/
WITH denso_pubs AS (      -- 1.  All DENSO-assigned patents with valid filing dates
    SELECT DISTINCT p."publication_number"
    FROM PATENTS.PATENTS.PUBLICATIONS p,
         LATERAL FLATTEN(INPUT => p."assignee_harmonized") ah
    WHERE   UPPER(ah.value:"name"::string) = 'DENSO CORP'
        AND p."filing_date" IS NOT NULL
        AND p."filing_date" > 0
),

citing_events AS (        -- 2.  Publications that cite any DENSO patent
    SELECT
        cp."publication_number"                           AS citing_pub,
        ah.value:"name"::string                           AS citing_assignee,
        cp."cpc"                                          AS cpc_variant
    FROM PATENTS.PATENTS.PUBLICATIONS  cp
         , LATERAL FLATTEN(INPUT => cp."citation")  ct
         , LATERAL FLATTEN(INPUT => cp."assignee_harmonized") ah
    WHERE   ct.value:"publication_number"::string IN (SELECT "publication_number" FROM denso_pubs)
        AND cp."filing_date" IS NOT NULL
        AND cp."filing_date" > 0
        AND UPPER(ah.value:"name"::string) <> 'DENSO CORP'    -- exclude self-citations
),

citing_with_cpc AS (      -- 3.  Keep only the primary CPC code (first=true) and take its 4-digit subclass
    SELECT
        ce.citing_assignee,
        SUBSTR(cp.value:"code"::string, 1, 4) AS cpc_subclass
    FROM citing_events ce,
         LATERAL FLATTEN(INPUT => ce.cpc_variant) cp
    WHERE cp.value:"first"::boolean = TRUE
),

cpc_titles AS (           -- 4.  CPC subclass titles (symbols of length 4)
    SELECT
        "symbol"     AS cpc_subclass,
        "titleFull"  AS cpc_title
    FROM PATENTS.PATENTS.CPC_DEFINITION
    WHERE LENGTH("symbol") = 4
)

SELECT
    cwc.citing_assignee          AS "CITING_ASSIGNEE",
    ct.cpc_title                 AS "CPC_SUBCLASS_TITLE",
    COUNT(*)                     AS "CITATION_COUNT"
FROM citing_with_cpc   cwc
LEFT JOIN cpc_titles   ct
       ON ct.cpc_subclass = cwc.cpc_subclass
GROUP BY
    cwc.citing_assignee,
    ct.cpc_title
ORDER BY
    "CITATION_COUNT" DESC,
    "CITING_ASSIGNEE",
    "CPC_SUBCLASS_TITLE";