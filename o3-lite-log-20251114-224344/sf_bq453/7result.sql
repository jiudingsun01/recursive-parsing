/*  Variant‐level Hardy-Weinberg statistics and allele frequencies
    for all variants on chromosome 17 between positions
    41 196 311 and 41 277 499 (inclusive).                                             */

WITH variants_region AS (          -- 1. variants inside the requested window
    SELECT *
    FROM "_1000_GENOMES"."_1000_GENOMES"."VARIANTS"
    WHERE "reference_name" = '17'
      AND "start" BETWEEN 41196311 AND 41277499
),

/* 2. Build a comma-separated list of DISTINCT alternate bases for each variant */
alt_list AS (
    SELECT
        v."reference_name",
        v."start",
        v."end",
        v."reference_bases",
        LISTAGG(DISTINCT alt.value::string, ',' )
            WITHIN GROUP (ORDER BY alt.value::string)      AS "alternate_bases",
        v."VT",
        v."AF",
        v."AFR_AF",
        v."EUR_AF",
        v."ASN_AF",
        v."AMR_AF"
    FROM variants_region v,
         LATERAL FLATTEN(input => v."alternate_bases") alt
    GROUP BY
        v."reference_name",
        v."start",
        v."end",
        v."reference_bases",
        v."VT",
        v."AF",
        v."AFR_AF",
        v."EUR_AF",
        v."ASN_AF",
        v."AMR_AF"
),

/* 3. Count observed genotypes (only considering ref=0 / first-alt=1 alleles) */
genotype_counts AS (
    SELECT
        v."reference_name",
        v."start",
        v."end",
        SUM(IFF(c.value:"genotype"[0]::int = 0 AND c.value:"genotype"[1]::int = 0 , 1, 0))                              AS obs_hom_ref,
        SUM(IFF(
                (c.value:"genotype"[0]::int = 0 AND c.value:"genotype"[1]::int = 1) OR
                (c.value:"genotype"[0]::int = 1 AND c.value:"genotype"[1]::int = 0), 1, 0))                             AS obs_het,
        SUM(IFF(c.value:"genotype"[0]::int = 1 AND c.value:"genotype"[1]::int = 1 , 1, 0))                              AS obs_hom_alt,
        SUM(IFF(
                c.value:"genotype"[0]::int IN (0,1) AND c.value:"genotype"[1]::int IN (0,1),
                1, 0))                                                                                                   AS total_genotypes
    FROM variants_region v,
         LATERAL FLATTEN(input => v."call") c
    GROUP BY
        v."reference_name",
        v."start",
        v."end"
),

/* 4. Hardy-Weinberg calculations */
hwe AS (
    SELECT
        gc.*,
        /* allele frequency of first alternate allele */
        ( (2*gc.obs_hom_alt + gc.obs_het) / (2.0 * gc.total_genotypes) )                              AS p_alt,
        /* expected genotype counts under HWE */
        gc.total_genotypes * POWER(1 - ((2*gc.obs_hom_alt + gc.obs_het)/(2.0*gc.total_genotypes)), 2) AS exp_hom_ref,
        2 * gc.total_genotypes * ((2*gc.obs_hom_alt + gc.obs_het)/(2.0*gc.total_genotypes))
                               * (1 - ((2*gc.obs_hom_alt + gc.obs_het)/(2.0*gc.total_genotypes)))     AS exp_het,
        gc.total_genotypes * POWER(((2*gc.obs_hom_alt + gc.obs_het)/(2.0*gc.total_genotypes)), 2)     AS exp_hom_alt
    FROM genotype_counts gc
),

/* 5. χ² statistic */
chi_sq AS (
    SELECT
        h.*,
        COALESCE(POWER(h.obs_hom_ref - h.exp_hom_ref,2)/NULLIF(h.exp_hom_ref,0),0) +
        COALESCE(POWER(h.obs_het      - h.exp_het     ,2)/NULLIF(h.exp_het     ,0),0) +
        COALESCE(POWER(h.obs_hom_alt  - h.exp_hom_alt ,2)/NULLIF(h.exp_hom_alt ,0),0)  AS chi_squared
    FROM hwe h
)

SELECT
    a."reference_name",
    a."start",
    a."end",
    a."reference_bases",
    a."alternate_bases",
    a."VT"                              AS variant_type,
    ROUND(cs.chi_squared , 4)           AS chi_squared,
    cs.total_genotypes,
    cs.obs_hom_ref,
    cs.obs_het,
    cs.obs_hom_alt,
    ROUND(cs.exp_hom_ref , 4)           AS exp_hom_ref,
    ROUND(cs.exp_het      , 4)          AS exp_het,
    ROUND(cs.exp_hom_alt  , 4)          AS exp_hom_alt,
    ROUND(cs.p_alt        , 4)          AS allele_freq_calc,
    ROUND(a."AF"       , 4)             AS AF_overall,
    ROUND(a."AFR_AF"   , 4)             AS AFR_AF,
    ROUND(a."EUR_AF"   , 4)             AS EUR_AF,
    ROUND(a."ASN_AF"   , 4)             AS ASN_AF,
    ROUND(a."AMR_AF"   , 4)             AS AMR_AF
FROM alt_list a
JOIN chi_sq cs
  ON a."reference_name" = cs."reference_name"
 AND a."start"          = cs."start"
 AND a."end"            = cs."end"
ORDER BY a."start";