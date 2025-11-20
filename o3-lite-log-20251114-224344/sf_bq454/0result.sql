/*  Common autosomal variants (AF ≥ 0.05) – sharing counts per super-population   */
WITH variants_autosomal AS (           -- 1) keep only autosomal loci
    SELECT
        v."reference_name",
        v."start",
        v."end",
        v."AFR_AF",
        v."EUR_AF",
        v."AMR_AF",
        v."ASN_AF",
        v."call"
    FROM "_1000_GENOMES"."_1000_GENOMES"."VARIANTS" v
    WHERE v."reference_name" NOT IN ('X','Y','MT')
),
calls_with_alt AS (                    -- 2-3) explode calls, keep samples with ≥1 alt allele
    SELECT DISTINCT
        va."reference_name",
        va."start",
        va."end",
        va."AFR_AF",
        va."EUR_AF",
        va."AMR_AF",
        va."ASN_AF",
        c.value:"call_set_name"::STRING            AS "Sample"
    FROM variants_autosomal            va,
         LATERAL FLATTEN(input => va."call")   c,           -- one row per call
         LATERAL FLATTEN(input => c.value:"genotype") g     -- one row per allele
    WHERE g.value::INT > 0                                   -- at least one non-reference allele
),
calls_with_pop AS (                    -- 4) attach super-population
    SELECT
        a."reference_name",
        a."start",
        a."end",
        a."AFR_AF",
        a."EUR_AF",
        a."AMR_AF",
        a."ASN_AF",
        si."Super_Population"          AS super_pop,
        a."Sample"
    FROM calls_with_alt a
    JOIN "_1000_GENOMES"."_1000_GENOMES"."SAMPLE_INFO" si
          ON a."Sample" = si."Sample"
    WHERE si."Super_Population" IS NOT NULL
),
variant_pop_counts AS (                -- 5-6) per (variant , super-pop) stats & AF filter
    SELECT
        super_pop,
        "reference_name",
        "start",
        "end",
        COUNT(DISTINCT "Sample")                       AS samples_with_alt,
        CASE super_pop                                 -- pick correct AF column
            WHEN 'AFR' THEN MAX("AFR_AF")
            WHEN 'EUR' THEN MAX("EUR_AF")
            WHEN 'AMR' THEN MAX("AMR_AF")
            WHEN 'ASN' THEN MAX("ASN_AF")
            ELSE NULL
        END                                            AS pop_af
    FROM calls_with_pop
    GROUP BY super_pop, "reference_name", "start", "end"
    HAVING
        CASE super_pop
            WHEN 'AFR' THEN MAX("AFR_AF")
            WHEN 'EUR' THEN MAX("EUR_AF")
            WHEN 'AMR' THEN MAX("AMR_AF")
            WHEN 'ASN' THEN MAX("ASN_AF")
            ELSE NULL
        END IS NOT NULL
        AND
        CASE super_pop
            WHEN 'AFR' THEN MAX("AFR_AF")
            WHEN 'EUR' THEN MAX("EUR_AF")
            WHEN 'AMR' THEN MAX("AMR_AF")
            WHEN 'ASN' THEN MAX("ASN_AF")
            ELSE 0
        END >= 0.05                                     -- common variants only
),
summary AS (                       -- 7) how many variants are shared by N samples
    SELECT
        super_pop,
        samples_with_alt       AS samples_sharing_variant,
        COUNT(*)               AS variants_shared_by_sample_count
    FROM variant_pop_counts
    GROUP BY super_pop, samples_with_alt
),
pop_size AS (                      -- 8) total number of samples per super-population
    SELECT
        "Super_Population"      AS super_pop,
        COUNT(DISTINCT "Sample") AS total_population_size
    FROM "_1000_GENOMES"."_1000_GENOMES"."SAMPLE_INFO"
    GROUP BY "Super_Population"
)
SELECT
    s.super_pop,
    p.total_population_size,
    TRUE  AS variant_is_common,          -- AF ≥ 0.05 by construction
    s.samples_sharing_variant,
    s.variants_shared_by_sample_count
FROM summary s
JOIN pop_size p
  ON s.super_pop = p.super_pop
ORDER BY
    s.super_pop,
    s.samples_sharing_variant;