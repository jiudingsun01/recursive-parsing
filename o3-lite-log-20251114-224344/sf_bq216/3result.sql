WITH ref AS (  -- embedding vector and filing year of the reference patent
    SELECT  
        a."embedding_v1"                AS ref_vec,
        TO_NUMBER(SUBSTR(p."filing_date"::STRING, 1, 4)) AS ref_year
    FROM  PATENTS_GOOGLE.PATENTS_GOOGLE."ABS_AND_EMB"  a
    JOIN  PATENTS_GOOGLE.PATENTS_GOOGLE."PUBLICATIONS" p
          ON a."publication_number" = p."publication_number"
    WHERE a."publication_number" = 'US-9741766-B2'
), 

ref_flat AS (  -- flatten the reference embedding once
    SELECT  
        (f.value)::FLOAT  AS ref_val,
        f.index           AS idx
    FROM  ref, LATERAL FLATTEN(input => ref.ref_vec) f
),

candidates AS (  -- all other patents filed in the same year with embeddings
    SELECT  
        b."publication_number",
        b."embedding_v1"               AS cand_vec
    FROM  PATENTS_GOOGLE.PATENTS_GOOGLE."ABS_AND_EMB"  b
    JOIN  PATENTS_GOOGLE.PATENTS_GOOGLE."PUBLICATIONS" p2
          ON b."publication_number" = p2."publication_number"
    WHERE b."publication_number" <> 'US-9741766-B2'
      AND b."embedding_v1" IS NOT NULL
      AND TO_NUMBER(SUBSTR(p2."filing_date"::STRING, 1, 4)) = (SELECT ref_year FROM ref)
),

cand_flat AS (  -- flatten each candidate’s embedding
    SELECT  
        c."publication_number",
        (f.value)::FLOAT  AS cand_val,
        f.index           AS idx
    FROM  candidates  c,
          LATERAL FLATTEN(input => c.cand_vec) f
)

SELECT 
    cf."publication_number"
FROM        cand_flat  cf
JOIN        ref_flat   rf
      ON    cf.idx = rf.idx
GROUP BY    cf."publication_number"
ORDER BY    SUM(cf.cand_val * rf.ref_val) DESC   -- dot-product similarity
LIMIT 5;