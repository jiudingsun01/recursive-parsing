WITH longest_ref AS (   -- reference (contig) having the greatest length
    SELECT 
        "name"   AS reference_name,
        "length" AS reference_length
    FROM GENOMICS_CANNABIS.GENOMICS_CANNABIS.MNPR01_REFERENCE_201703
    ORDER BY "length" DESC
    LIMIT 1
), 
variants_on_longest AS (  -- variants on that reference with any genotype allele > 0
    SELECT DISTINCT m."variant_id" AS VARIANT_ID
    FROM GENOMICS_CANNABIS.GENOMICS_CANNABIS.MNPR01_201703 m
    JOIN longest_ref lr
      ON m."reference_name" = lr.reference_name
    , LATERAL FLATTEN(input => m."call")          AS c
    , LATERAL FLATTEN(input => c.value:"genotype") AS g
    WHERE TRY_TO_NUMBER(g.value::STRING) > 0
),
variant_totals AS (       -- count of such variants
    SELECT COUNT(*) AS variant_count
    FROM variants_on_longest
)
SELECT
    lr.reference_name,
    lr.reference_length,
    vt.variant_count,
    ROUND(vt.variant_count / lr.reference_length::FLOAT, 4) AS variant_density
FROM longest_ref lr
CROSS JOIN variant_totals vt;