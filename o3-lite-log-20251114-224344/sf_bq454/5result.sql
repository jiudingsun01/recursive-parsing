WITH pop_sizes AS (   /* size of every super-population */
    SELECT 
        "Super_Population"                       AS super_pop,
        COUNT(DISTINCT "Sample")                 AS pop_size
    FROM _1000_GENOMES._1000_GENOMES.SAMPLE_INFO
    WHERE "Super_Population" IS NOT NULL
    GROUP BY "Super_Population"
),

variants_calls AS (   /* explode call array for autosomal variants */
    SELECT
        v."reference_name"                       AS chr,
        v."start"                                AS pos,
        v."reference_bases"                      AS ref,
        v."alternate_bases"                      AS alt,
        c.value:"call_set_name"::string          AS sample_id,
        c.value:"genotype"                       AS gt_array
    FROM _1000_GENOMES._1000_GENOMES.VARIANTS v,
         LATERAL FLATTEN( INPUT => v."call" ) c
    WHERE v."reference_name" NOT IN ('X','Y','MT')
),

variants_carriers AS ( /* keep (variant, sample) pairs where sample carries ≥1 ALT allele */
    SELECT
        vc.chr,
        vc.pos,
        vc.ref,
        vc.alt,
        vc.sample_id
    FROM (
        SELECT
            vc.chr,
            vc.pos,
            vc.ref,
            vc.alt,
            vc.sample_id,
            MAX(CASE WHEN g.value::int > 0 THEN 1 ELSE 0 END) AS has_alt
        FROM variants_calls vc,
             LATERAL FLATTEN( INPUT => vc.gt_array ) g
        GROUP BY
            vc.chr, vc.pos, vc.ref, vc.alt, vc.sample_id
    ) vc
    WHERE has_alt = 1
),

carriers_super AS (    /* attach super-population to each carrier */
    SELECT
        vch.chr,
        vch.pos,
        vch.ref,
        vch.alt,
        si."Super_Population"      AS super_pop,
        vch.sample_id
    FROM variants_carriers vch
    JOIN _1000_GENOMES._1000_GENOMES.SAMPLE_INFO si
      ON vch.sample_id = si."Sample"
    WHERE si."Super_Population" IS NOT NULL
),

variant_counts AS (    /* #carriers per variant within each super-population */
    SELECT
        chr,
        pos,
        ref,
        alt,
        super_pop,
        COUNT(DISTINCT sample_id)  AS sample_count
    FROM carriers_super
    GROUP BY
        chr, pos, ref, alt, super_pop
),

common_variants AS (   /* retain variants with AF ≥ 0.05 in that super-population */
    SELECT
        vc.*,
        ps.pop_size
    FROM variant_counts vc
    JOIN pop_sizes ps
      ON vc.super_pop = ps.super_pop
    WHERE (vc.sample_count * 1.0) / ps.pop_size >= 0.05
)

SELECT
    super_pop                                   AS "Super_Population",
    pop_size                                    AS "Population_Size",
    TRUE                                        AS "Is_Common_AF_GE_0.05",
    sample_count                                AS "Num_Samples_with_Variant",
    COUNT(*)                                    AS "Num_Variants_Shared_By_This_Many_Samples"
FROM common_variants
GROUP BY
    super_pop,
    pop_size,
    sample_count
ORDER BY
    super_pop,
    sample_count;