WITH target_pub AS (
    SELECT 
        "filing_date"
    FROM PATENTS_GOOGLE.PATENTS_GOOGLE."PUBLICATIONS"
    WHERE "publication_number" = 'US-9741766-B2'
    ORDER BY "filing_date" DESC
    LIMIT 1
),
target_emb AS (
    SELECT 
        f."INDEX"                      AS idx,
        CAST(f."VALUE" AS FLOAT)       AS val
    FROM PATENTS_GOOGLE.PATENTS_GOOGLE."ABS_AND_EMB" a,
         LATERAL FLATTEN(input => a."embedding_v1") f,
         target_pub tp
    WHERE a."publication_number" = 'US-9741766-B2'
),
candidates AS (
    SELECT 
        p."publication_number"
    FROM PATENTS_GOOGLE.PATENTS_GOOGLE."PUBLICATIONS" p
    JOIN PATENTS_GOOGLE.PATENTS_GOOGLE."ABS_AND_EMB" a
      ON p."publication_number" = a."publication_number"
    WHERE FLOOR(p."filing_date" / 10000) = (SELECT FLOOR("filing_date" / 10000) FROM target_pub)
      AND p."publication_number" <> 'US-9741766-B2'
),
cand_flat AS (
    SELECT 
        c."publication_number",
        f."INDEX"                    AS idx,
        CAST(f."VALUE" AS FLOAT)     AS val
    FROM candidates c
    JOIN PATENTS_GOOGLE.PATENTS_GOOGLE."ABS_AND_EMB" a
      ON c."publication_number" = a."publication_number",
         LATERAL FLATTEN(input => a."embedding_v1") f
),
dot_product AS (
    SELECT 
        cf."publication_number",
        SUM(cf.val * te.val) AS similarity
    FROM cand_flat cf
    JOIN target_emb te
      ON cf.idx = te.idx
    GROUP BY cf."publication_number"
)
SELECT 
    "publication_number"
FROM dot_product
ORDER BY similarity DESC
LIMIT 5;