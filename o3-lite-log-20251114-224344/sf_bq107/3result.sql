WITH longest_ref AS (  -- reference with the greatest length
    SELECT 
        "name"   AS ref_name,
        "length" AS ref_length
    FROM GENOMICS_CANNABIS.GENOMICS_CANNABIS.MNPR01_REFERENCE_201703
    ORDER BY "length" DESC
    LIMIT 1
),
-- variants on the longest reference that have at least one genotype > 0
variants_on_longest AS (
    SELECT DISTINCT
        v."variant_id"
    FROM GENOMICS_CANNABIS.GENOMICS_CANNABIS.MNPR01_201703 v
    JOIN longest_ref lr
      ON v."reference_name" = lr.ref_name
    , LATERAL FLATTEN(input => v."call")      AS c
    , LATERAL FLATTEN(input => c.value:"genotype") AS g
    WHERE g.value::INT > 0                    -- retain if any genotype > 0
)
-- calculate variant density
SELECT 
    ROUND(COUNT(*)::FLOAT / MAX(lr.ref_length), 4) AS variant_density
FROM variants_on_longest
CROSS JOIN longest_ref lr;