SELECT 
    sample_name,
    COUNT(*) AS hom_ref_position_count
FROM (
    SELECT 
        hr.value::string AS sample_name
    FROM HUMAN_GENOME_VARIANTS.HUMAN_GENOME_VARIANTS."_1000_GENOMES_PHASE_3_OPTIMIZED_SCHEMA_VARIANTS_20150220" v,
         LATERAL FLATTEN(input => v."hom_ref_call") hr
    WHERE ARRAY_SIZE(v."alternate_bases") = 1            -- exactly one alternate allele
) AS tmp
GROUP BY sample_name
ORDER BY hom_ref_position_count DESC
LIMIT 10;