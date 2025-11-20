WITH target AS (   -- 1) filing year of the focal patent
    SELECT 
        "publication_number",
        "filing_date",
        FLOOR("filing_date" / 10000) AS filing_year
    FROM PATENTS_GOOGLE.PATENTS_GOOGLE."PUBLICATIONS"
    WHERE "publication_number" = 'US-9741766-B2'
),

target_cpc4 AS (  -- 2) 4-digit CPC codes of the focal patent
    SELECT DISTINCT
        SUBSTR(cpc_item.value:"code"::STRING, 1, 4) AS cpc4
    FROM PATENTS_GOOGLE.PATENTS_GOOGLE."PUBLICATIONS" p,
         LATERAL FLATTEN(input => p."cpc") AS cpc_item
    WHERE p."publication_number" = 'US-9741766-B2'
),

same_year_pubs AS (  -- 3) all other patents filed in the same year
    SELECT 
        p."publication_number"
    FROM PATENTS_GOOGLE.PATENTS_GOOGLE."PUBLICATIONS" p
    JOIN target t
      ON FLOOR(p."filing_date" / 10000) = t.filing_year
    WHERE p."publication_number" <> 'US-9741766-B2'
      AND p."filing_date" IS NOT NULL
),

cand_cpc4 AS (  -- 4) 4-digit CPC codes of those same-year patents
    SELECT 
        s."publication_number",
        SUBSTR(cpc_item.value:"code"::STRING, 1, 4) AS cpc4
    FROM same_year_pubs            s
    JOIN PATENTS_GOOGLE.PATENTS_GOOGLE."PUBLICATIONS" p
      ON p."publication_number" = s."publication_number",
         LATERAL FLATTEN(input => p."cpc") AS cpc_item
),

overlap_score AS (  -- 5) count shared CPC4 codes with the focal patent
    SELECT
        c."publication_number",
        COUNT(DISTINCT c.cpc4) AS shared_cpc4_cnt
    FROM cand_cpc4 c
    WHERE c.cpc4 IN (SELECT cpc4 FROM target_cpc4)
    GROUP BY c."publication_number"
)

-- 6) top-5 most similar patents (highest shared CPC4 count)
SELECT 
    "publication_number"
FROM overlap_score
ORDER BY shared_cpc4_cnt DESC, "publication_number"
LIMIT 5;