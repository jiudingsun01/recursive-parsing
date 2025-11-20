WITH sample_pop AS (  -- map samples to their super-populations
    SELECT
        "Sample"           AS sample_id,
        "Super_Population" AS super_pop
    FROM "_1000_GENOMES"."_1000_GENOMES"."SAMPLE_INFO"
    WHERE "Super_Population" IS NOT NULL
),
pop_size AS (         -- population size of each super-population
    SELECT
        super_pop,
        COUNT(*) AS pop_size
    FROM sample_pop
    GROUP BY super_pop
),
/*  For every autosomal variant and super-population
    * sample_count      – # samples carrying ≥1 alt allele
    * alt_allele_count  – total # alt alleles observed            */
variant_counts AS (
    SELECT
        v."reference_name"                 AS chr,
        v."start"                          AS pos,
        sp.super_pop                       AS super_pop,
        COUNT(DISTINCT CASE WHEN g.value::INT <> 0 THEN sp.sample_id END)
                                            AS sample_count,
        COUNT(CASE WHEN g.value::INT <> 0 THEN 1 END)
                                            AS alt_allele_count
    FROM "_1000_GENOMES"."_1000_GENOMES"."VARIANTS" v
    CROSS JOIN LATERAL FLATTEN(input => v."call")                f
    CROSS JOIN LATERAL FLATTEN(input => f.value:"genotype")      g
    JOIN sample_pop sp
      ON sp.sample_id = (f.value:"call_set_name")::STRING
    WHERE v."reference_name" NOT IN ('X','Y','MT')  -- autosomes only
    GROUP BY v."reference_name", v."start", sp.super_pop
),
variant_freq AS (     -- compute allele frequency per super-population
    SELECT
        vc.super_pop,
        ps.pop_size,
        vc.sample_count,
        vc.alt_allele_count / (ps.pop_size * 2.0) AS allele_freq
    FROM variant_counts vc
    JOIN pop_size     ps
      ON vc.super_pop = ps.super_pop
),
common_variant_dist AS ( -- distribution of common variants
    SELECT
        super_pop,
        pop_size,
        sample_count,
        COUNT(*) AS variants_shared
    FROM variant_freq
    WHERE allele_freq >= 0.05        -- common (AF ≥ 0.05)
      AND sample_count > 0
    GROUP BY super_pop, pop_size, sample_count
)
SELECT
    super_pop        AS "Super_Population",
    pop_size         AS "Population_Size",
    TRUE             AS "Is_Common_Variant",
    sample_count     AS "Samples_With_Variant",
    variants_shared  AS "Variants_Shared_By_These_Samples"
FROM common_variant_dist
ORDER BY "Super_Population", "Samples_With_Variant";