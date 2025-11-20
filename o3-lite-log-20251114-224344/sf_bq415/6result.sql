SELECT
    f.value:"name"::STRING                              AS "Sample",
    COUNT(*)                                            AS "Hom_Ref_Single_Alt_Count"
FROM HUMAN_GENOME_VARIANTS.HUMAN_GENOME_VARIANTS._1000_GENOMES_PHASE_3_VARIANTS_20150220 AS v,
     LATERAL FLATTEN(input => v."call") AS f           -- explode per-sample genotype records
WHERE ARRAY_SIZE(v."alternate_bases") = 1              -- keep sites with exactly one ALT allele
  AND f.value:"genotype"[0]::NUMBER = 0                -- first allele is reference
  AND f.value:"genotype"[1]::NUMBER = 0                -- second allele is reference
GROUP BY "Sample"
ORDER BY "Hom_Ref_Single_Alt_Count" DESC
LIMIT 10;