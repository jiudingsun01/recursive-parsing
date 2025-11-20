WITH variant_samples AS (
    SELECT
        hom_ref.value::STRING AS "Sample"
    FROM "HUMAN_GENOME_VARIANTS"."HUMAN_GENOME_VARIANTS"."_1000_GENOMES_PHASE_3_OPTIMIZED_SCHEMA_VARIANTS_20150220" v
         ,LATERAL FLATTEN(INPUT => v."hom_ref_call") hom_ref
    WHERE ARRAY_SIZE(v."alternate_bases") = 1          -- keep sites with exactly one alternate allele
)
SELECT
    "Sample",
    COUNT(*) AS "Num_Positions"
FROM variant_samples
GROUP BY "Sample"
ORDER BY "Num_Positions" DESC
LIMIT 10;