WITH sample_pop AS (          -- map every sample to its super-population
    SELECT 
        "Sample"                AS sample_id,
        "Super_Population"      AS super_pop
    FROM _1000_GENOMES._1000_GENOMES."SAMPLE_INFO"
    WHERE "Super_Population" IS NOT NULL
), 

pop_size AS (                 -- size of each super-population
    SELECT 
        super_pop,
        COUNT(DISTINCT sample_id) AS pop_size
    FROM sample_pop
    GROUP BY super_pop
), 

/*  One row per (variant, super-population) that is common (AF ≥ 0.05) 
    on autosomes only                                               */
variant_superpop AS (
      SELECT 'AFR' AS super_pop,
             "reference_name",
             "start",
             "reference_bases",
             "alternate_bases",
             "call"
      FROM _1000_GENOMES._1000_GENOMES."VARIANTS"
      WHERE "reference_name" NOT IN ('X','Y','MT')
        AND "AFR_AF" >= 0.05

 UNION ALL
      SELECT 'AMR',
             "reference_name",
             "start",
             "reference_bases",
             "alternate_bases",
             "call"
      FROM _1000_GENOMES._1000_GENOMES."VARIANTS"
      WHERE "reference_name" NOT IN ('X','Y','MT')
        AND "AMR_AF" >= 0.05

 UNION ALL
      SELECT 'EUR',
             "reference_name",
             "start",
             "reference_bases",
             "alternate_bases",
             "call"
      FROM _1000_GENOMES._1000_GENOMES."VARIANTS"
      WHERE "reference_name" NOT IN ('X','Y','MT')
        AND "EUR_AF" >= 0.05

 UNION ALL
      SELECT 'ASN',
             "reference_name",
             "start",
             "reference_bases",
             "alternate_bases",
             "call"
      FROM _1000_GENOMES._1000_GENOMES."VARIANTS"
      WHERE "reference_name" NOT IN ('X','Y','MT')
        AND "ASN_AF" >= 0.05
), 

/* explode the per-sample calls and keep genotype array            */
variant_calls AS (
    SELECT
        vs.super_pop,
        vs."reference_name",
        vs."start",
        vs."reference_bases",
        vs."alternate_bases",
        c.value:"call_set_name"::STRING  AS sample_id,
        c.value:"genotype"              AS genotype_arr
    FROM variant_superpop vs,
         LATERAL FLATTEN(input => vs."call") c
), 

/* keep only samples from the same super-population that carry ≥1 
   alternate allele (any element of genotype array > 0)            */
alt_carriers AS (
    SELECT DISTINCT
        vc.super_pop,
        vc."reference_name",
        vc."start",
        vc."reference_bases",
        vc."alternate_bases",
        vc.sample_id
    FROM variant_calls vc
    JOIN sample_pop sp
          ON sp.sample_id = vc.sample_id
         AND sp.super_pop = vc.super_pop
    , LATERAL FLATTEN(input => vc.genotype_arr) g
    WHERE g.value::INT > 0            -- has at least one non-reference allele
), 

/* count number of samples in each super-population carrying the variant */
variant_sample_counts AS (
    SELECT
        super_pop,
        "reference_name",
        "start",
        "reference_bases",
        "alternate_bases",
        COUNT(DISTINCT sample_id) AS sample_count
    FROM alt_carriers
    GROUP BY super_pop, "reference_name", "start", "reference_bases", "alternate_bases"
), 

/* distribution of sample counts per super-population               */
distribution AS (
    SELECT
        vsc.super_pop,
        ps.pop_size,
        TRUE                        AS is_common_variant,   -- by construction
        vsc.sample_count            AS num_samples_with_variant,
        COUNT(*)                    AS num_variants_shared_by_that_many_samples
    FROM variant_sample_counts vsc
    JOIN pop_size ps
      ON ps.super_pop = vsc.super_pop
    GROUP BY vsc.super_pop, ps.pop_size, vsc.sample_count
)

SELECT
    super_pop                             AS "Super_Population",
    pop_size                              AS "Population_Size",
    is_common_variant                     AS "Is_Common_Variant",
    num_samples_with_variant              AS "Num_Samples_With_Variant",
    num_variants_shared_by_that_many_samples AS "Num_Variants_Shared_By_That_Many_Samples"
FROM distribution
ORDER BY "Super_Population", "Num_Samples_With_Variant";