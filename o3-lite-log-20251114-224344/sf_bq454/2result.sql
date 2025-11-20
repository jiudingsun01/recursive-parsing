WITH
/* 1. Map every sample to its super-population */
sample_superpop AS (
    SELECT 
        "Sample"                AS sample_id,
        "Super_Population"      AS super_pop
    FROM _1000_GENOMES._1000_GENOMES."SAMPLE_INFO"
    WHERE "Super_Population" IS NOT NULL
),

/* 2. Determine population size of each super-population */
pop_sizes AS (
    SELECT 
        super_pop,
        COUNT(*) AS pop_size
    FROM sample_superpop
    GROUP BY super_pop
),

/* 3. For each variant, keep only samples that carry ≥1 alternate allele */
alt_alleles AS (
    SELECT
        v."reference_name"                                AS chr,
        v."start"                                         AS pos,
        v."reference_bases"                               AS ref,
        v."alternate_bases"                               AS alt,
        s.super_pop                                       AS super_pop,
        cs.value:"call_set_name"::STRING                  AS sample_id,
        SUM( CASE WHEN g.value::INT > 0 THEN 1 ELSE 0 END )  AS alt_allele_cnt_sample   -- 1 or 2
    FROM _1000_GENOMES._1000_GENOMES."VARIANTS" v
    CROSS JOIN LATERAL FLATTEN( input => v."call" ) cs
    CROSS JOIN LATERAL FLATTEN( input => cs.value:"genotype" ) g
    JOIN sample_superpop s
      ON s.sample_id = cs.value:"call_set_name"::STRING
    WHERE v."reference_name" NOT IN ('X','Y','MT')               -- autosomes only
    GROUP BY
        v."reference_name",
        v."start",
        v."reference_bases",
        v."alternate_bases",
        s.super_pop,
        cs.value:"call_set_name"::STRING
    HAVING SUM( CASE WHEN g.value::INT > 0 THEN 1 ELSE 0 END ) > 0
),

/* 4. Aggregate within each super-population per variant */
variant_pop_stats AS (
    SELECT
        chr,
        pos,
        ref,
        alt,
        super_pop,
        COUNT(*)                              AS samples_with_alt,
        SUM(alt_allele_cnt_sample)            AS total_alt_alleles
    FROM alt_alleles
    GROUP BY chr, pos, ref, alt, super_pop
)

/* 5. Final counts: for common variants (AF ≥ 0.05) count how many variants are shared by N samples */
SELECT
    vps.super_pop                                   AS "SUPER_POPULATION",
    ps.pop_size                                     AS "POPULATION_SIZE",
    TRUE                                            AS "IS_COMMON_VARIANT",
    vps.samples_with_alt                            AS "SAMPLES_WITH_VARIANT",
    COUNT(*)                                        AS "VARIANT_COUNT"
FROM variant_pop_stats vps
JOIN pop_sizes ps
  ON vps.super_pop = ps.super_pop
WHERE (vps.total_alt_alleles / (2.0 * ps.pop_size)) >= 0.05          -- common allele frequency
GROUP BY
    vps.super_pop,
    ps.pop_size,
    vps.samples_with_alt
ORDER BY
    vps.super_pop,
    vps.samples_with_alt;