WITH filtered AS (   /* 1.  keep only chr17 variants in the requested span                     */
    SELECT
        v."reference_name",
        v."start",
        v."end",
        v."reference_bases",
        v."alternate_bases",
        v."VT",
        v."AF",
        v."AFR_AF",
        v."EUR_AF",
        v."ASN_AF",
        v."AMR_AF",
        v."call"
    FROM _1000_GENOMES._1000_GENOMES."VARIANTS" v
    WHERE v."reference_name" = '17'
      AND v."start" BETWEEN 41196311 AND 41277499
),
genotype_counts AS (   /* 2.  count the observed genotypes for every variant                  */
    SELECT
        f."reference_name",
        f."start",
        f."end",
        f."reference_bases",
        f."alternate_bases"::STRING                     AS "alternate_bases",
        f."VT"                                          AS "variant_type",
        f."AF"                                          AS overall_af,
        f."AFR_AF",
        f."EUR_AF",
        f."ASN_AF",
        f."AMR_AF",
        COUNT(*)                                        AS total_genotypes,
        SUM(CASE WHEN g.value:"genotype"[0]::INT = 0 
                     AND g.value:"genotype"[1]::INT = 0            THEN 1 ELSE 0 END) AS hom_ref_obs,
        SUM(CASE WHEN g.value:"genotype"[0]::INT != g.value:"genotype"[1]::INT        THEN 1 ELSE 0 END) AS het_obs,
        SUM(CASE WHEN g.value:"genotype"[0]::INT = g.value:"genotype"[1]::INT 
                     AND g.value:"genotype"[0]::INT <> 0           THEN 1 ELSE 0 END) AS hom_alt_obs
    FROM filtered f,
         LATERAL FLATTEN( INPUT => f."call") g
    WHERE ARRAY_SIZE( g.value:"genotype") = 2
    GROUP BY
        f."reference_name",
        f."start",
        f."end",
        f."reference_bases",
        f."alternate_bases",
        f."VT",
        f."AF",
        f."AFR_AF",
        f."EUR_AF",
        f."ASN_AF",
        f."AMR_AF"
),
hwe AS (               /* 3.  compute allele freqs, expected counts, χ²                       */
    SELECT
        gc.*,
        /* allele frequencies from observed genotypes */
        ( (2*gc.hom_ref_obs + gc.het_obs)::FLOAT ) / NULLIF( 2*gc.total_genotypes , 0 )  AS p_ref,
        ( (2*gc.hom_alt_obs + gc.het_obs)::FLOAT ) / NULLIF( 2*gc.total_genotypes , 0 )  AS q_alt
    FROM genotype_counts gc
)
SELECT
    "reference_name",
    "start",
    "end",
    "reference_bases",
    "alternate_bases",
    "variant_type",
    ROUND( overall_af , 4 )            AS overall_af,
    ROUND( "AFR_AF" , 4 )              AS afr_af,
    ROUND( "EUR_AF" , 4 )              AS eur_af,
    ROUND( "ASN_AF" , 4 )              AS asn_af,
    ROUND( "AMR_AF" , 4 )              AS amr_af,
    total_genotypes,
    hom_ref_obs,
    het_obs,
    hom_alt_obs,
    ROUND( total_genotypes * POWER( p_ref , 2 ) , 4 )                    AS hom_ref_exp,
    ROUND( total_genotypes * 2 * p_ref * q_alt       , 4 )               AS het_exp,
    ROUND( total_genotypes * POWER( q_alt , 2 ) , 4 )                    AS hom_alt_exp,
    ROUND(
          CASE 
              WHEN total_genotypes > 0 
                   AND total_genotypes * POWER( p_ref , 2 )  > 0
                   AND total_genotypes * 2 * p_ref * q_alt   > 0
                   AND total_genotypes * POWER( q_alt , 2 )  > 0
              THEN  (POWER( hom_ref_obs - total_genotypes * POWER( p_ref , 2 ) , 2 ) 
                      / (total_genotypes * POWER( p_ref , 2 ))) +
                    (POWER( het_obs      - total_genotypes * 2 * p_ref * q_alt , 2 ) 
                      / (total_genotypes * 2 * p_ref * q_alt)) +
                    (POWER( hom_alt_obs - total_genotypes * POWER( q_alt , 2 ) , 2 ) 
                      / (total_genotypes * POWER( q_alt , 2 )))
          END , 4 )                                                       AS chi_squared_hwe
FROM hwe
ORDER BY "start";