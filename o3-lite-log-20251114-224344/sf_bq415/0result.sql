SELECT 
    sample_name,
    COUNT(*) AS hom_ref_single_alt_positions
FROM (
    SELECT 
        f.value:"name"::STRING AS sample_name
    FROM HUMAN_GENOME_VARIANTS.HUMAN_GENOME_VARIANTS."_1000_GENOMES_PHASE_3_VARIANTS_20150220" t,
         LATERAL FLATTEN(input => t."call") f
    WHERE ARRAY_SIZE(t."alternate_bases") = 1                           -- exactly one ALT allele
      AND f.value:"genotype"[0]::INT = 0                                -- first allele is reference
      AND f.value:"genotype"[1]::INT = 0                                -- second allele is reference
) sub
GROUP BY sample_name
ORDER BY hom_ref_single_alt_positions DESC
LIMIT 10;