SELECT
    sample_id,
    COUNT(*) AS hom_ref_single_alt_sites
FROM (
    -- pull out each sample that is homozygous-reference (genotype 0/0)
    SELECT
        f.value::STRING AS sample_id
    FROM
        HUMAN_GENOME_VARIANTS.HUMAN_GENOME_VARIANTS."_1000_GENOMES_PHASE_3_OPTIMIZED_SCHEMA_VARIANTS_20150220",
        LATERAL FLATTEN(input => "hom_ref_call") AS f
    -- keep only variant records that have exactly one alternate allele
    WHERE
        ARRAY_SIZE("alternate_bases") = 1
) AS hom_ref_samples
GROUP BY
    sample_id
ORDER BY
    hom_ref_single_alt_sites DESC
LIMIT 10;