/* Variant–level Hardy-Weinberg χ² test and related statistics
   for chromosome 17, positions 41 196 311 – 41 277 499           */

WITH filtered AS (      -- 1. variants in requested interval
    SELECT
        "reference_name",
        "start",
        "end"                                AS "end_pos",
        "reference_bases",
        "alternate_bases",
        "VT",
        "HWE",
        "AF",
        "AFR_AF",
        "EUR_AF",
        "ASN_AF",
        "AMR_AF",
        "call"
    FROM "_1000_GENOMES"."_1000_GENOMES"."VARIANTS"
    WHERE "reference_name" = '17'
      AND "start" BETWEEN 41196311 AND 41277499
),

genotype_classes AS (   -- 2. explode calls → per‐sample genotypes
    SELECT
        f.*,
        g.g0,
        g.g1,
        CASE
            WHEN g.g0 IS NULL OR g.g1 IS NULL                THEN 'missing'
            WHEN g.g0 = 0 AND g.g1 = 0                       THEN 'hom_ref'
            WHEN g.g0 = g.g1                                 THEN 'hom_alt'
            ELSE                                                  'het'
        END                                                 AS genotype_class
    FROM filtered f,
         LATERAL FLATTEN(INPUT => f."call")          c,
         LATERAL (
             SELECT  (c.value:"genotype"[0])::INT  AS g0,
                     (c.value:"genotype"[1])::INT  AS g1
         ) g
),

counts AS (              -- 3. observed genotype counts per variant
    SELECT
        "reference_name",
        "start",
        "end_pos",
        "reference_bases",
        "alternate_bases",
        "VT",
        "HWE",
        "AF",
        "AFR_AF",
        "EUR_AF",
        "ASN_AF",
        "AMR_AF",
        COUNT(*)                                            AS total_genotypes,
        SUM(CASE WHEN genotype_class = 'hom_ref' THEN 1 ELSE 0 END) AS hom_ref_obs,
        SUM(CASE WHEN genotype_class = 'het'      THEN 1 ELSE 0 END) AS het_obs,
        SUM(CASE WHEN genotype_class = 'hom_alt' THEN 1 ELSE 0 END) AS hom_alt_obs
    FROM genotype_classes
    WHERE genotype_class <> 'missing'
    GROUP BY "reference_name","start","end_pos","reference_bases",
             "alternate_bases","VT","HWE","AF","AFR_AF",
             "EUR_AF","ASN_AF","AMR_AF"
),

expected AS (            -- 4. allele freqs, expected counts
    SELECT
        *,
        /* allele freqs (p = ref, q = alt) */
        ((2*hom_ref_obs + het_obs)::FLOAT) / (2*total_genotypes)  AS p_ref,
        ((2*hom_alt_obs + het_obs)::FLOAT) / (2*total_genotypes)  AS q_alt,

        /* expected counts under H-W */
        total_genotypes * POWER( ((2*hom_ref_obs + het_obs)::FLOAT) / (2*total_genotypes), 2 ) AS hom_ref_exp,
        total_genotypes * 2 *
            ((2*hom_ref_obs + het_obs)::FLOAT / (2*total_genotypes)) *
            ((2*hom_alt_obs + het_obs)::FLOAT / (2*total_genotypes))                           AS het_exp,
        total_genotypes * POWER( ((2*hom_alt_obs + het_obs)::FLOAT) / (2*total_genotypes), 2 ) AS hom_alt_exp
    FROM counts
),

chi2 AS (                 -- 5. χ² statistic
    SELECT
        "reference_name",
        "start",
        "end_pos"                                              AS "end",
        "reference_bases",
        TO_VARCHAR("alternate_bases")                          AS "alternate_bases",
        "VT",
        "HWE",
        total_genotypes,
        hom_ref_obs,
        ROUND(hom_ref_exp, 4)  AS hom_ref_expected,
        het_obs,
        ROUND(het_exp,      4) AS het_expected,
        hom_alt_obs,
        ROUND(hom_alt_exp,  4) AS hom_alt_expected,
        /* χ² = Σ (O−E)² / E */
        ROUND(
              COALESCE( POWER(hom_ref_obs - hom_ref_exp, 2) / NULLIF(hom_ref_exp, 0), 0 )
            + COALESCE( POWER(het_obs      - het_exp,      2) / NULLIF(het_exp,      0), 0 )
            + COALESCE( POWER(hom_alt_obs  - hom_alt_exp,  2) / NULLIF(hom_alt_exp,  0), 0 )
        , 4)                                                   AS chi_squared,
        /* allele freqs from table */
        "AF"      AS AF_overall,
        "AFR_AF",
        "EUR_AF",
        "ASN_AF",
        "AMR_AF"
    FROM expected
)

SELECT
    "reference_name",
    "start",
    "end",
    "reference_bases",
    "alternate_bases",
    "VT",
    chi_squared,
    total_genotypes              AS total_calls,
    hom_ref_obs, hom_ref_expected,
    het_obs,     het_expected,
    hom_alt_obs, hom_alt_expected,
    AF_overall,
    "AFR_AF", "EUR_AF", "ASN_AF", "AMR_AF"
FROM chi2
ORDER BY "start";