SELECT 
    sample_id,
    COUNT(*) AS hom_ref_single_alt_count
FROM (
    SELECT
        f.value::string AS sample_id
    FROM HUMAN_GENOME_VARIANTS.HUMAN_GENOME_VARIANTS."_1000_GENOMES_PHASE_3_OPTIMIZED_SCHEMA_VARIANTS_20150220" v,
         LATERAL FLATTEN(input => v."hom_ref_call") f
    WHERE ARRAY_SIZE(v."alternate_bases") = 1
) t
GROUP BY sample_id
ORDER BY hom_ref_single_alt_count DESC
LIMIT 10;