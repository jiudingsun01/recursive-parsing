WITH base AS (
    /* 1. variants on chr17 within the requested interval */
    SELECT
        v."reference_name",
        v."start",
        v."end",
        v."reference_bases",
        v."alternate_bases"::STRING                AS alt_bases,
        v."VT"                                     AS variant_type,
        v."HWE"                                    AS chi_squared_score,
        v."AF",
        v."AFR_AF",
        v."EUR_AF",
        v."ASN_AF",
        v."AMR_AF",
        v."call"
    FROM "_1000_GENOMES"."_1000_GENOMES"."VARIANTS" v
    WHERE v."reference_name" = '17'
      AND v."start" BETWEEN 41196311 AND 41277499
), calls AS (
    /* 2. explode per-sample genotype calls */
    SELECT
        b."reference_name",
        b."start",
        b."end",
        b."reference_bases",
        b.alt_bases,
        b.variant_type,
        b.chi_squared_score,
        b."AF",
        b."AFR_AF",
        b."EUR_AF",
        b."ASN_AF",
        b."AMR_AF",
        fc.value:"genotype"        AS gt          -- array [allele1 , allele2]
    FROM base b,
         LATERAL FLATTEN (INPUT => b."call") fc
), observed AS (
    /* 3. observed genotype class counts */
    SELECT
        "reference_name",
        "start",
        "end",
        "reference_bases",
        alt_bases,
        variant_type,
        chi_squared_score,
        "AF",
        "AFR_AF",
        "EUR_AF",
        "ASN_AF",
        "AMR_AF",
        COUNT(gt)                                                             AS total_genotypes,
        SUM( IFF(gt IS NOT NULL AND gt[0]::INT = 0 AND gt[1]::INT = 0 ,1,0) ) AS obs_hom_ref,
        SUM( IFF(gt IS NOT NULL AND (
                    (gt[0]::INT = 0 AND gt[1]::INT = 1) OR
                    (gt[0]::INT = 1 AND gt[1]::INT = 0)),1,0) )              AS obs_het,
        SUM( IFF(gt IS NOT NULL AND gt[0]::INT = 1 AND gt[1]::INT = 1 ,1,0) ) AS obs_hom_alt
    FROM calls
    GROUP BY
        "reference_name","start","end","reference_bases",alt_bases,
        variant_type,chi_squared_score,"AF","AFR_AF","EUR_AF","ASN_AF","AMR_AF"
)
SELECT
    "reference_name",
    "start",
    "end",
    "reference_bases",
    alt_bases                                  AS "alternate_bases",
    variant_type,
    chi_squared_score,
    total_genotypes,
    obs_hom_ref,
    obs_het,
    obs_hom_alt,
    /* Hardy-Weinberg expected counts */
    ROUND( POWER(1 - (2*obs_hom_alt + obs_het)/(2.0*total_genotypes), 2) * total_genotypes , 4) AS exp_hom_ref,
    ROUND( 2 * ( (2*obs_hom_alt + obs_het)/(2.0*total_genotypes) )
              * (1 - (2*obs_hom_alt + obs_het)/(2.0*total_genotypes) )
              * total_genotypes , 4)                                            AS exp_het,
    ROUND( POWER((2*obs_hom_alt + obs_het)/(2.0*total_genotypes), 2) * total_genotypes , 4) AS exp_hom_alt,
    /* cohort allele frequency */
    ROUND( (2*obs_hom_alt + obs_het)/(2.0*total_genotypes) , 4)                 AS allele_frequency,
    /* 1KG population AFs */
    ROUND("AFR_AF",4)  AS afr_af,
    ROUND("EUR_AF",4)  AS eur_af,
    ROUND("ASN_AF",4)  AS asn_af,
    ROUND("AMR_AF",4)  AS amr_af
FROM observed
ORDER BY "start";