WITH target_vec AS (
    /* 1.  Embedding vector (indexed) for US-9741766-B2 */
    SELECT 
        f.seq  AS idx,
        f.value::FLOAT AS val
    FROM PATENTS_GOOGLE.PATENTS_GOOGLE.ABS_AND_EMB t,
         LATERAL FLATTEN(INPUT => PARSE_JSON(t."embedding_v1")) f
    WHERE t."publication_number" = 'US-9741766-B2'
),
target_year AS (
    /* 2.  Filing year of US-9741766-B2 */
    SELECT FLOOR(p."filing_date" / 10000) AS filing_year
    FROM PATENTS_GOOGLE.PATENTS_GOOGLE.PUBLICATIONS p
    WHERE p."publication_number" = 'US-9741766-B2'
),
same_year_pubs AS (
    /* 3.  All publications filed in the same year, having embeddings */
    SELECT 
        p."publication_number",
        a."embedding_v1"
    FROM PATENTS_GOOGLE.PATENTS_GOOGLE.PUBLICATIONS  p
    JOIN PATENTS_GOOGLE.PATENTS_GOOGLE.ABS_AND_EMB   a
      ON p."publication_number" = a."publication_number"
    CROSS JOIN target_year ty
    WHERE FLOOR(p."filing_date" / 10000) = ty.filing_year
      AND p."publication_number" <> 'US-9741766-B2'
),
candidate_vecs AS (
    /* 4.  Flatten embeddings of candidate patents */
    SELECT
        s."publication_number",
        f.seq  AS idx,
        f.value::FLOAT AS val
    FROM same_year_pubs s,
         LATERAL FLATTEN(INPUT => PARSE_JSON(s."embedding_v1")) f
),
dot_products AS (
    /* 5.  Dot-product similarity with target vector */
    SELECT
        c."publication_number",
        SUM(c.val * t.val) AS similarity
    FROM candidate_vecs c
    JOIN target_vec t
      ON c.idx = t.idx
    GROUP BY c."publication_number"
)
SELECT 
    "publication_number"
FROM dot_products
ORDER BY similarity DESC
LIMIT 5;