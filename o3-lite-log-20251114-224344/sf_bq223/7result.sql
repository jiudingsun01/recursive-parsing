WITH denso_pubs AS (   -- 1) Patents whose harmonised assignee is DENSO CORP
    SELECT DISTINCT
           p."publication_number"
    FROM   PATENTS.PATENTS.PUBLICATIONS p,
           LATERAL FLATTEN(INPUT => p."assignee_harmonized") ah
    WHERE  ah.value:"name" IS NOT NULL
      AND  UPPER(ah.value:"name"::STRING) LIKE 'DENSO CORP%'         -- DENSO CORP patents
),

citing_base AS (       -- 2) Publications that cite at least one DENSO CORP patent
    SELECT DISTINCT
           p."publication_number" AS citing_pub,
           p."assignee_harmonized" AS assignee_var,
           p."cpc"                 AS cpc_var
    FROM   PATENTS.PATENTS.PUBLICATIONS p,
           LATERAL FLATTEN(INPUT => p."citation") c
           JOIN denso_pubs dp
             ON UPPER(c.value:"publication_number"::STRING) = UPPER(dp."publication_number")
    WHERE  p."filing_date" IS NOT NULL
),

citing_assignee AS (   -- 3) Extract citing assignees, exclude DENSO CORP itself
    SELECT
           cb.citing_pub,
           ca.value:"name"::STRING AS citing_assignee,
           cb.cpc_var
    FROM   citing_base cb,
           LATERAL FLATTEN(INPUT => cb.assignee_var) ca
    WHERE  ca.value:"name" IS NOT NULL
      AND  UPPER(ca.value:"name"::STRING) NOT LIKE 'DENSO CORP%'
),

primary_cpc AS (       -- 4) Choose one primary CPC code per citing publication
    SELECT
           ca.citing_pub,
           ca.citing_assignee,
           cp.value:"code"::STRING  AS cpc_code,
           ROW_NUMBER() OVER (
                 PARTITION BY ca.citing_pub
                 ORDER BY CASE WHEN COALESCE(cp.value:"first"::BOOLEAN, FALSE) THEN 0 ELSE 1 END,
                          cp.index
           ) AS rn
    FROM   citing_assignee ca,
           LATERAL FLATTEN(INPUT => ca.cpc_var) cp
)

-- 5) Aggregate results with CPC subclass titles
SELECT
       pc.citing_assignee                                   AS "CITING_ASSIGNEE",
       COALESCE(cd."titleFull", 'UNKNOWN')                  AS "PRIMARY_CPC_SUBCLASS_TITLE",
       COUNT(DISTINCT pc.citing_pub)                        AS "CITATION_COUNT"
FROM   primary_cpc pc
       LEFT JOIN PATENTS.PATENTS.CPC_DEFINITION cd
              ON cd."symbol" = pc.cpc_code
WHERE  pc.rn = 1                                            -- keep only the selected primary CPC
GROUP  BY pc.citing_assignee, cd."titleFull"
ORDER  BY "CITATION_COUNT" DESC;