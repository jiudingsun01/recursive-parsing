WITH longest_ref AS (
    /* 1.  Identify the reference sequence with the greatest length */
    SELECT 
        "name"   AS reference_name,
        "length"
    FROM GENOMICS_CANNABIS.GENOMICS_CANNABIS."MNPR01_REFERENCE_201703"
    ORDER BY "length" DESC
    LIMIT 1
),
variants_with_genotype AS (
    /* 2.  Keep only those variant rows on that reference where at least one
           sample has a genotype allele > 0                                        */
    SELECT DISTINCT
        v."variant_id"
    FROM GENOMICS_CANNABIS.GENOMICS_CANNABIS."MNPR01_TRANSCRIPTOME_201703" v
    JOIN longest_ref lr
      ON v."reference_name" = lr.reference_name
    , LATERAL FLATTEN(input => v."call")         AS c        -- expand calls array
    , LATERAL FLATTEN(input => c.value:"genotype") AS g      -- expand genotype array
    WHERE TRY_TO_NUMBER(g.value::string) > 0                 -- at least one alt allele
)
SELECT
    lr.reference_name,
    lr."length"                 AS reference_length,
    COUNT(vwg."variant_id")     AS variant_count,
    ROUND(COUNT(vwg."variant_id") / lr."length", 4) 
                                AS variant_density
FROM longest_ref lr
LEFT JOIN variants_with_genotype vwg
       ON 1=1                              -- join to aggregate over all kept variants
GROUP BY
    lr.reference_name,
    lr."length";