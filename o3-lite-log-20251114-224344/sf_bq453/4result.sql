WITH filtered AS (
    /* 1. Select biallelic variants on chr17 within the requested interval */
    SELECT
        "reference_name",
        "start",
        "end",
        "reference_bases",
        "alternate_bases",
        "VT"   AS variant_type,
        "HWE"  AS chi_squared,
        "AF",
        "AF1",
        "AFR_AF",
        "EUR_AF",
        "ASN_AF",
        "AMR_AF",
        "call"
    FROM "_1000_GENOMES"."_1000_GENOMES"."VARIANTS"
    WHERE "reference_name" = '17'
      AND "start" BETWEEN 41196311 AND 41277499
      AND ARRAY_SIZE("alternate_bases") = 1            -- keep biallelic sites
),
calls_expanded AS (
    /* 2. Flatten the calls array (one row per sample per variant) */
    SELECT
        f.*,
        c.value AS call_value
    FROM filtered AS f,
         LATERAL FLATTEN(INPUT => f."call") AS c
),
genotype_parsed AS (
    /* 3. Parse genotypes into individual allele integers */
    SELECT
        "reference_name",
        "start",
        "end",
        "reference_bases",
        ARRAY_TO_STRING("alternate_bases"::ARRAY, '')     AS "alt_bases",
        variant_type,
        chi_squared,
        "AF",
        "AF1",
        "AFR_AF",
        "EUR_AF",
        "ASN_AF",
        "AMR_AF",
        COALESCE(call_value:"genotype"[0]::INT, 0) AS allele1,
        COALESCE(call_value:"genotype"[1]::INT, 0) AS allele2
    FROM calls_expanded
),
genotype_counts AS (
    /* 4. Obtain observed genotype counts per variant */
    SELECT
        "reference_name",
        "start",
        "end",
        "reference_bases",
        "alt_bases",
        variant_type,
        chi_squared,
        "AF",
        "AF1",
        "AFR_AF",
        "EUR_AF",
        "ASN_AF",
        "AMR_AF",
        COUNT(*)                                                                     AS total_genotypes,
        SUM(CASE WHEN allele1 = 0 AND allele2 = 0 THEN 1 ELSE 0 END)                 AS obs_hom_ref,
        SUM(CASE WHEN (allele1 = 0 AND allele2 = 1) OR (allele1 = 1 AND allele2 = 0)
                 THEN 1 ELSE 0 END)                                                  AS obs_het,
        SUM(CASE WHEN allele1 = 1 AND allele2 = 1 THEN 1 ELSE 0 END)                 AS obs_hom_alt
    FROM genotype_parsed
    GROUP BY
        "reference_name",
        "start",
        "end",
        "reference_bases",
        "alt_bases",
        variant_type,
        chi_squared,
        "AF",
        "AF1",
        "AFR_AF",
        "EUR_AF",
        "ASN_AF",
        "AMR_AF"
),
hwe_calc AS (
    /* 5. Compute allele frequencies and expected counts under HWE */
    SELECT
        "reference_name",
        "start",
        "end",
        "reference_bases",
        "alt_bases"                                        AS "alternate_bases",
        variant_type,
        chi_squared                                        AS chi_squared_score,
        total_genotypes,
        obs_hom_ref,
        obs_het,
        obs_hom_alt,
        /* observed allele frequencies */
        ((obs_het + 2 * obs_hom_alt)::FLOAT) / (2 * total_genotypes)                AS freq_alt_observed,
        1 - (((obs_het + 2 * obs_hom_alt)::FLOAT) / (2 * total_genotypes))          AS freq_ref_observed,
        /* expected genotype counts under HWE */
        ROUND(POWER(1 - (((obs_het + 2 * obs_hom_alt)::FLOAT) / (2 * total_genotypes)), 2)
              * total_genotypes, 4)                                                 AS exp_hom_ref,
        ROUND(2 * (1 - (((obs_het + 2 * obs_hom_alt)::FLOAT) / (2 * total_genotypes)))
              * (((obs_het + 2 * obs_hom_alt)::FLOAT) / (2 * total_genotypes))
              * total_genotypes, 4)                                                 AS exp_het,
        ROUND(POWER((((obs_het + 2 * obs_hom_alt)::FLOAT) / (2 * total_genotypes)), 2)
              * total_genotypes, 4)                                                 AS exp_hom_alt,
        /* 1KG allele frequencies */
        "AF"     AS af_overall,
        "AF1"    AS af1,
        "AFR_AF" AS afr_af,
        "EUR_AF" AS eur_af,
        "ASN_AF" AS asn_af,
        "AMR_AF" AS amr_af
    FROM genotype_counts
)
SELECT
    "reference_name",
    "start"               AS start_position,
    "end"                 AS end_position,
    "reference_bases",
    "alternate_bases",
    variant_type,
    chi_squared_score,
    total_genotypes,
    obs_hom_ref,
    obs_het,
    obs_hom_alt,
    exp_hom_ref,
    exp_het,
    exp_hom_alt,
    ROUND(freq_ref_observed, 4) AS freq_ref_observed,
    ROUND(freq_alt_observed, 4) AS freq_alt_observed,
    af_overall,
    af1,
    afr_af,
    eur_af,
    asn_af,
    amr_af
FROM hwe_calc
ORDER BY "start";