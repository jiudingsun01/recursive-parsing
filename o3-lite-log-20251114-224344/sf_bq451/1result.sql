WITH variant_filter AS (
    -- 1.  SNPs on chromosome X excluding the two PAR intervals
    SELECT 
        v."call"
    FROM "_1000_GENOMES"."_1000_GENOMES"."VARIANTS" v
    WHERE  v."reference_name" = 'X'
       AND v."VT"              = 'SNP'
       AND NOT (
                v."start" BETWEEN 59999      AND 2699519
             OR v."start" BETWEEN 154931042  AND 155260559
           )
), calls_expanded AS (
    -- 2.  Expand the call array so that each row is one sample / variant call
    SELECT
        c.value:"call_set_name"::STRING  AS sample_id ,
        c.value:"genotype"               AS genotype
    FROM variant_filter,
         LATERAL FLATTEN(input => variant_filter."call") c
    WHERE c.value:"genotype" IS NOT NULL  -- must have at least one allele
), typed_calls AS (
    -- 3.  Classify each genotype
    SELECT
        sample_id,
        genotype,
        genotype[0]::INT                          AS allele1,
        genotype[1]::INT                          AS allele2,
        CASE
            WHEN allele1 = 0 AND allele2 = 0                              THEN 'HOM_REF'
            WHEN allele1 IS NOT NULL 
                 AND allele2 IS NOT NULL 
                 AND allele1 = allele2 
                 AND allele1 > 0                                           THEN 'HOM_ALT'
            WHEN (allele1 IS NULL OR allele2 IS NULL OR allele1 <> allele2)
                 AND (NVL(allele1,0) > 0 OR NVL(allele2,0) > 0)            THEN 'HET'
            ELSE NULL
        END                                                              AS genotype_type
    FROM calls_expanded
)
-- 4.  Aggregate counts and compute percentages
SELECT
    sample_id                                        AS "Sample_ID",
    COUNT(*)                                         AS "Callable_Sites",
    SUM(CASE WHEN genotype_type = 'HOM_REF' THEN 1 ELSE 0 END)            AS "Homozygous_Ref",
    SUM(CASE WHEN genotype_type = 'HOM_ALT' THEN 1 ELSE 0 END)            AS "Homozygous_Alt",
    SUM(CASE WHEN genotype_type = 'HET'      THEN 1 ELSE 0 END)            AS "Heterozygous",
    SUM(CASE WHEN genotype_type IN ('HOM_ALT','HET') THEN 1 ELSE 0 END)   AS "Total_SNVs",
    ROUND(
        SUM(CASE WHEN genotype_type = 'HET' THEN 1 ELSE 0 END) * 100.0
        / NULLIF(SUM(CASE WHEN genotype_type IN ('HOM_ALT','HET') THEN 1 ELSE 0 END),0)
    ,4)                                                                   AS "Pct_Heterozygous_in_SNVs",
    ROUND(
        SUM(CASE WHEN genotype_type = 'HOM_ALT' THEN 1 ELSE 0 END) * 100.0
        / NULLIF(SUM(CASE WHEN genotype_type IN ('HOM_ALT','HET') THEN 1 ELSE 0 END),0)
    ,4)                                                                   AS "Pct_Homozygous_Alt_in_SNVs"
FROM typed_calls
WHERE genotype_type IS NOT NULL          -- keep only callable classifications
GROUP BY sample_id
ORDER BY "Pct_Heterozygous_in_SNVs" DESC, "Sample_ID";