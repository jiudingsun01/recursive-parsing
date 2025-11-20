WITH filtered_variants AS (          -- 1. keep SNPs on chr X outside excluded intervals
    SELECT
        v."call"
    FROM "_1000_GENOMES"."_1000_GENOMES"."VARIANTS" v
    WHERE v."reference_name" = 'X'
      AND v."VT" = 'SNP'
      AND NOT (v."start" BETWEEN 59999       AND 2699519)
      AND NOT (v."start" BETWEEN 154931042   AND 155260559)
), 

flattened_calls AS (                 -- 2. explode calls to one row per sample
    SELECT
        c.value:"call_set_name"::STRING  AS sample_id,
        (c.value:"genotype"[0])::NUMBER  AS allele1,
        (c.value:"genotype"[1])::NUMBER  AS allele2
    FROM filtered_variants fv,
         LATERAL FLATTEN(input => fv."call") c
    WHERE c.value:"genotype" IS NOT NULL
), 

categorized AS (                     -- 3. classify each genotype
    SELECT
        sample_id,
        CASE WHEN allele1 = 0 AND NVL(allele2,0) = 0                              THEN 1 ELSE 0 END AS hom_ref,
        CASE WHEN allele1 IS NOT NULL AND allele2 IS NOT NULL 
                  AND allele1 = allele2 AND allele1 > 0                           THEN 1 ELSE 0 END AS hom_alt,
        CASE WHEN (allele1 IS DISTINCT FROM allele2 OR allele2 IS NULL)
                  AND (NVL(allele1,0) > 0 OR NVL(allele2,0) > 0)                  THEN 1 ELSE 0 END AS het
    FROM flattened_calls
)

-- 4. aggregate and compute metrics
SELECT
    sample_id                                                             AS "Sample",
    COUNT(*)                                                              AS "CALLABLE_SITES",
    SUM(hom_ref)                                                          AS "HOMOZYGOUS_REFERENCE_CT",
    SUM(hom_alt)                                                          AS "HOMOZYGOUS_ALTERNATE_CT",
    SUM(het)                                                              AS "HETEROZYGOUS_CT",
    (SUM(hom_alt) + SUM(het))                                             AS "SNV_CT",
    ROUND(100.0 * SUM(het)     / NULLIF(SUM(hom_alt) + SUM(het), 0), 4)   AS "HET_PCT_SNVS",
    ROUND(100.0 * SUM(hom_alt) / NULLIF(SUM(hom_alt) + SUM(het), 0), 4)   AS "HOM_ALT_PCT_SNVS"
FROM categorized
GROUP BY sample_id
ORDER BY "HET_PCT_SNVS" DESC, "Sample";