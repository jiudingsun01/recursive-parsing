/* ---------------------------------------------------------------------------
   Find the five patents filed in the same year as US-9741766-B2 that are
   most similar to it technologically, where similarity is approximated by
   the count of shared 4-digit CPC codes.
---------------------------------------------------------------------------*/
WITH target_pub AS (          -- locate the focal patent robustly
    SELECT 
        p."publication_number",
        p."filing_date",
        FLOOR(p."filing_date" / 10000)                   AS filing_year
    FROM PATENTS_GOOGLE.PATENTS_GOOGLE."PUBLICATIONS" p
    WHERE UPPER(p."publication_number")     LIKE '%9741766%'
      AND UPPER(p."country_code")           = 'US'
    ORDER BY CASE WHEN UPPER(p."kind_code") = 'B2' THEN 0 ELSE 1 END
    LIMIT 1
),

target_cpc AS (               -- extract its distinct 4-digit CPC codes
    SELECT DISTINCT 
           SUBSTR(cpc_item.value:"code"::STRING, 1, 4)   AS cpc4
    FROM PATENTS_GOOGLE.PATENTS_GOOGLE."PUBLICATIONS" p,
         LATERAL FLATTEN(input => p."cpc") cpc_item
    WHERE p."publication_number" = (SELECT "publication_number" FROM target_pub)
),

same_year_pubs AS (           -- all other publications filed in the same year
    SELECT 
        p."publication_number"
    FROM PATENTS_GOOGLE.PATENTS_GOOGLE."PUBLICATIONS" p, target_pub t
    WHERE p."publication_number" <> t."publication_number"
      AND p."filing_date" > 0
      AND FLOOR(p."filing_date" / 10000) = t.filing_year
),

candidate_cpc AS (            -- CPC codes of those same-year publications
    SELECT 
        sy."publication_number",
        SUBSTR(cpc_item.value:"code"::STRING, 1, 4)      AS cpc4
    FROM same_year_pubs sy
    JOIN PATENTS_GOOGLE.PATENTS_GOOGLE."PUBLICATIONS" p
      ON p."publication_number" = sy."publication_number",
         LATERAL FLATTEN(input => p."cpc") cpc_item
),

overlap_counts AS (           -- how many CPC-4 codes overlap with the target
    SELECT
        c."publication_number",
        COUNT(DISTINCT c.cpc4)                           AS overlap_count
    FROM candidate_cpc c
    JOIN target_cpc  tc
      ON c.cpc4 = tc.cpc4
    GROUP BY c."publication_number"
)

SELECT 
    "publication_number"
FROM overlap_counts
ORDER BY overlap_count DESC, "publication_number"
LIMIT 5;