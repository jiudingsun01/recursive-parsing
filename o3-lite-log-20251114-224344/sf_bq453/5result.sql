WITH variant_calls AS (
    /* 1. variants on chr17 in the target interval; expand the CALL array so
          each row is one genotype (call) */
    SELECT
        v."reference_name",
        v."start",
        v."end",
        v."reference_bases",
        ARRAY_TO_STRING(ARRAY_DISTINCT(v."alternate_bases"), ',')               AS "alternate_bases",
        v."VT"                                                                  AS "variant_type",
        v."HWE"                                                                 AS "chi_squared",
        v."AF"                                                                  AS "AF_overall",
        v."AFR_AF",
        v."EUR_AF",
        v."AMR_AF",
        v."ASN_AF",
        v."AN"                                                                  AS "AN_1KG",
        v."AC"                                                                  AS "AC_1KG",
        f.value:"genotype"                                                      AS genotype
    FROM "_1000_GENOMES"."_1000_GENOMES"."VARIANTS" v,
         LATERAL FLATTEN(input => v."call") f
    WHERE v."reference_name" = '17'
      AND v."start" BETWEEN 41196311 AND 41277499
),
/* 2. classify each genotype as HOM_REF / HET / HOM_ALT (diploids only) */
genotype_classes AS (
    SELECT
        *,
        CASE
            WHEN ARRAY_SIZE(genotype) = 2
                 AND genotype[0]::INTEGER = 0 AND genotype[1]::INTEGER = 0              THEN 'HOM_REF'
            WHEN ARRAY_SIZE(genotype) = 2
                 AND genotype[0]::INTEGER = genotype[1]::INTEGER
                 AND genotype[0]::INTEGER <> 0                                          THEN 'HOM_ALT'
            WHEN ARRAY_SIZE(genotype) = 2
                 AND genotype[0]::INTEGER <> genotype[1]::INTEGER                      THEN 'HET'
            ELSE 'OTHER'
        END AS gt_class
    FROM variant_calls
),
/* 3. aggregate genotype counts & allele counts per variant */
agg AS (
    SELECT
        "reference_name",
        "start",
        "end",
        "reference_bases",
        "alternate_bases",
        "variant_type",
        "chi_squared",
        COUNT_IF(gt_class IN ('HOM_REF','HET','HOM_ALT'))                               AS total_genotypes,
        COUNT_IF(gt_class = 'HOM_REF')                                                  AS obs_hom_ref,
        COUNT_IF(gt_class = 'HET')                                                      AS obs_het,
        COUNT_IF(gt_class = 'HOM_ALT')                                                  AS obs_hom_alt,
        /* allele counts derived from observed genotypes (biallelic assumption) */
        2*COUNT_IF(gt_class = 'HOM_REF') + COUNT_IF(gt_class = 'HET')                   AS ref_allele_cnt,
        2*COUNT_IF(gt_class = 'HOM_ALT') + COUNT_IF(gt_class = 'HET')                   AS alt_allele_cnt,
        MAX("AF_overall")                                                               AS AF_overall,
        MAX("AFR_AF")                                                                   AS AFR_AF,
        MAX("EUR_AF")                                                                   AS EUR_AF,
        MAX("AMR_AF")                                                                   AS AMR_AF,
        MAX("ASN_AF")                                                                   AS ASN_AF,
        MAX("AN_1KG")                                                                   AS AN_1KG,
        MAX("AC_1KG")                                                                   AS AC_1KG
    FROM genotype_classes
    WHERE gt_class <> 'OTHER'
    GROUP BY
        "reference_name","start","end","reference_bases",
        "alternate_bases","variant_type","chi_squared"
)
/* 4. calculate expected genotype counts under HWE and output */
SELECT
    "reference_name",
    "start",
    "end",
    "reference_bases",
    "alternate_bases",
    "variant_type",
    ROUND("chi_squared", 4)                                                     AS "chi_squared",
    total_genotypes,
    obs_hom_ref,
    obs_het,
    obs_hom_alt,
    ROUND( ref_allele_cnt::FLOAT / (2*total_genotypes), 4 )                     AS ref_allele_freq_obs,
    ROUND( alt_allele_cnt::FLOAT / (2*total_genotypes), 4 )                     AS alt_allele_freq_obs,
    ROUND( POWER( ref_allele_cnt::FLOAT / (2*total_genotypes), 2 )
           * total_genotypes , 4)                                               AS exp_hom_ref,
    ROUND( 2 * (ref_allele_cnt::FLOAT / (2*total_genotypes))
              * (alt_allele_cnt::FLOAT / (2*total_genotypes))
           * total_genotypes , 4)                                               AS exp_het,
    ROUND( POWER( alt_allele_cnt::FLOAT / (2*total_genotypes), 2 )
           * total_genotypes , 4)                                               AS exp_hom_alt,
    ROUND(AF_overall, 4)                                                        AS AF_overall_1KG,
    ROUND(AFR_AF, 4)                                                            AS AFR_AF,
    ROUND(EUR_AF, 4)                                                            AS EUR_AF,
    ROUND(AMR_AF, 4)                                                            AS AMR_AF,
    ROUND(ASN_AF, 4)                                                            AS ASN_AF,
    AN_1KG,
    AC_1KG
FROM agg
ORDER BY "start";