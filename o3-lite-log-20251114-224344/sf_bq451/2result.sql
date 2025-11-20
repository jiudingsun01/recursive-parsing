WITH variant_calls AS (   -- 1. keep SNPs on chr X outside the two excluded regions and explode per–sample calls
    SELECT
        c.value:"call_set_name"::STRING  AS sample_id ,
        c.value:"genotype"               AS gt
    FROM "_1000_GENOMES"."_1000_GENOMES"."VARIANTS"  v ,
         LATERAL FLATTEN ( INPUT => v."call") c
    WHERE v."reference_name" = 'X'
      AND v."VT" = 'SNP'          -- single-nucleotide polymorphisms
      AND NOT ( (v."start" BETWEEN 59999      AND 2699519)
             OR (v."start" BETWEEN 154931042  AND 155260559) )
),
genotypes AS (            -- 2. pull the two allele indices (second may be NULL on hemizygous calls)
    SELECT
        sample_id,
        gt[0]::INT  AS allele1,
        gt[1]::INT  AS allele2
    FROM variant_calls
    WHERE gt IS NOT NULL            -- at least one allele present
),
classified AS (           -- 3. classify each genotype
    SELECT
        sample_id,
        CASE
            WHEN allele1 = 0 AND (allele2 = 0 OR allele2 IS NULL)                     THEN 'homo_ref'
            WHEN allele1 > 0 AND (allele2 IS NULL OR allele2 = allele1)              THEN 'homo_alt'
            WHEN ( (allele1 IS NULL AND NVL(allele2,0) > 0)                          -- haploid alt
                   OR (allele2 IS NULL AND NVL(allele1,0) > 0)
                   OR (allele1 <> allele2) )                                         THEN 'hetero'
            ELSE 'other'
        END AS genotype_class
    FROM genotypes
)
-- 4. aggregate per sample and compute requested metrics
SELECT
    sample_id                                                          AS "Sample_ID",
    COUNT(*)                                                           AS "Callable_Sites",
    SUM(CASE WHEN genotype_class = 'homo_ref' THEN 1 ELSE 0 END)       AS "Homo_Ref_Count",
    SUM(CASE WHEN genotype_class = 'homo_alt' THEN 1 ELSE 0 END)       AS "Homo_Alt_Count",
    SUM(CASE WHEN genotype_class = 'hetero'    THEN 1 ELSE 0 END)      AS "Hetero_Count",
    SUM(CASE WHEN genotype_class IN ('homo_alt','hetero') THEN 1 END)  AS "SNV_Count",
    ROUND(
        100.0 * SUM(CASE WHEN genotype_class = 'hetero' THEN 1 ELSE 0 END)
        / NULLIF( SUM(CASE WHEN genotype_class IN ('homo_alt','hetero') THEN 1 END) , 0)
    , 4)                                                               AS "Percent_Hetero_in_SNVs",
    ROUND(
        100.0 * SUM(CASE WHEN genotype_class = 'homo_alt' THEN 1 ELSE 0 END)
        / NULLIF( SUM(CASE WHEN genotype_class IN ('homo_alt','hetero') THEN 1 END) , 0)
    , 4)                                                               AS "Percent_HomoAlt_in_SNVs"
FROM classified
WHERE genotype_class IN ('homo_ref','homo_alt','hetero')   -- ignore any unexpected classifications
GROUP BY sample_id
ORDER BY "Percent_Hetero_in_SNVs" DESC, "Sample_ID";