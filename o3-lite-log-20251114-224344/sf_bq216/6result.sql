WITH target AS (
    /* filing date and embedding of the focal patent */
    SELECT 
        pub."filing_date",
        emb."embedding_v1" AS embedding
    FROM PATENTS_GOOGLE.PATENTS_GOOGLE.PUBLICATIONS  AS pub
    JOIN PATENTS_GOOGLE.PATENTS_GOOGLE.ABS_AND_EMB   AS emb
          ON emb."publication_number" = pub."publication_number"
    WHERE pub."publication_number" = 'US-9741766-B2'
      AND pub."filing_date" IS NOT NULL
      AND emb."embedding_v1" IS NOT NULL
    LIMIT 1
), target_year AS (
    /* extract the focal patent’s filing year */
    SELECT 
        FLOOR("filing_date" / 10000)                          AS filing_year,
        embedding
    FROM target
), target_elements AS (
    /* explode the focal patent’s embedding into index-value pairs */
    SELECT 
        f.index::INT                                          AS idx,
        f.value::FLOAT                                        AS t_val
    FROM target, LATERAL FLATTEN(input => embedding) f
), candidates AS (
    /* patents filed in the same year with available embeddings */
    SELECT 
        pub."publication_number",
        emb."embedding_v1"                                    AS embedding
    FROM PATENTS_GOOGLE.PATENTS_GOOGLE.PUBLICATIONS  AS pub
    JOIN PATENTS_GOOGLE.PATENTS_GOOGLE.ABS_AND_EMB   AS emb
          ON emb."publication_number" = pub."publication_number"
    JOIN target_year ty
          ON FLOOR(pub."filing_date" / 10000) = ty.filing_year
    WHERE pub."publication_number" <> 'US-9741766-B2'
      AND pub."filing_date" IS NOT NULL
      AND emb."embedding_v1" IS NOT NULL
), candidate_elements AS (
    /* explode candidate embeddings */
    SELECT 
        c."publication_number",
        f.index::INT                                          AS idx,
        f.value::FLOAT                                        AS c_val
    FROM candidates c, LATERAL FLATTEN(input => c.embedding) f
), dot_products AS (
    /* compute dot-product similarity between each candidate and the target */
    SELECT
        ce."publication_number",
        SUM(ce.c_val * te.t_val)                              AS similarity_score
    FROM candidate_elements ce
    JOIN target_elements  te
          ON ce.idx = te.idx
    GROUP BY ce."publication_number"
)
SELECT 
    "publication_number"
FROM dot_products
ORDER BY similarity_score DESC
LIMIT 5;