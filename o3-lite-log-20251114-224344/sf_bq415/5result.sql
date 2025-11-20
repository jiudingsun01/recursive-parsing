WITH single_alt_variants AS (
    SELECT 
        "hom_ref_call"
    FROM HUMAN_GENOME_VARIANTS.HUMAN_GENOME_VARIANTS."_1000_GENOMES_PHASE_3_OPTIMIZED_SCHEMA_VARIANTS_20150220"
    WHERE ARRAY_SIZE("alternate_bases") = 1      -- keep only variants with exactly one ALT allele
)

SELECT 
    hr.value::string AS "Sample",
    COUNT(*)        AS "Hom_Ref_Single_Alt_Count"
FROM single_alt_variants,
     LATERAL FLATTEN(input => "hom_ref_call") hr   -- expand samples that are homozygous reference
GROUP BY 
    "Sample"
ORDER BY 
    "Hom_Ref_Single_Alt_Count" DESC
LIMIT 10;