SELECT 
    f.value::string AS "Sample",
    COUNT(*)        AS "HomRef_SingleAlt_Count"
FROM 
    HUMAN_GENOME_VARIANTS.HUMAN_GENOME_VARIANTS."_1000_GENOMES_PHASE_3_OPTIMIZED_SCHEMA_VARIANTS_20150220" v,
    LATERAL FLATTEN(input => v."hom_ref_call") f       -- expands the list of homozygous-reference samples
WHERE 
    ARRAY_SIZE(v."alternate_bases") = 1                -- keep variants having exactly one alternate allele
GROUP BY 
    f.value
ORDER BY 
    "HomRef_SingleAlt_Count" DESC
LIMIT 10;