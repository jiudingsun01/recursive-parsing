WITH sample_pop AS (                 -- Map each sample to its super-population
    SELECT 
        "Sample"           AS sample_name,
        "Super_Population" AS super_pop
    FROM "_1000_GENOMES"."_1000_GENOMES"."SAMPLE_INFO"
    WHERE "Super_Population" IS NOT NULL
),

variant_alleles AS (                 -- One row per (variant, sample, allele)
    SELECT
        v."start",
        v."end",
        cs.value:"call_set_name"::string           AS sample_name,
        allele.value::int                          AS allele_val
    FROM "_1000_GENOMES"."_1000_GENOMES"."VARIANTS"  v
         ,LATERAL FLATTEN(input => v."call")            cs          -- explode calls
         ,LATERAL FLATTEN(input => cs.value:"genotype") allele      -- explode the two alleles
    WHERE v."reference_name" = '12'
          AND allele.value IS NOT NULL
          AND allele.value::int >= 0                   -- skip missing (-1) alleles
),

per_sample_allele_counts AS (        -- Count ref / alt alleles per sample, per variant
    SELECT
        va."start",
        va."end",
        sp.super_pop,
        SUM(CASE WHEN va.allele_val = 0 THEN 1 ELSE 0 END) AS ref_cnt,
        SUM(CASE WHEN va.allele_val > 0 THEN 1 ELSE 0 END) AS alt_cnt
    FROM variant_alleles            va
    JOIN sample_pop                 sp
      ON sp.sample_name = va.sample_name
    GROUP BY va."start", va."end", sp.super_pop
),

agg AS (                             -- Build 2×2 table: cases = EAS, controls = non-EAS
    SELECT
        "start",
        "end",
        SUM(CASE WHEN super_pop = 'EAS' THEN alt_cnt ELSE 0 END) AS a_alt_case,
        SUM(CASE WHEN super_pop = 'EAS' THEN ref_cnt ELSE 0 END) AS b_ref_case,
        SUM(CASE WHEN super_pop <> 'EAS' THEN alt_cnt ELSE 0 END) AS c_alt_ctrl,
        SUM(CASE WHEN super_pop <> 'EAS' THEN ref_cnt ELSE 0 END) AS d_ref_ctrl
    FROM per_sample_allele_counts
    GROUP BY "start", "end"
),

stats AS (                           -- Compute Yates-corrected χ²
    SELECT
        "start",
        "end",
        a_alt_case  AS a,
        b_ref_case  AS b,
        c_alt_ctrl  AS c,
        d_ref_ctrl  AS d,
        (a_alt_case + b_ref_case + c_alt_ctrl + d_ref_ctrl)                                     AS N,
        ((a_alt_case + c_alt_ctrl) * (a_alt_case + b_ref_case)) / 
            NULLIF(a_alt_case + b_ref_case + c_alt_ctrl + d_ref_ctrl, 0)                        AS exp_alt_case,
        ((b_ref_case + d_ref_ctrl) * (a_alt_case + b_ref_case)) / 
            NULLIF(a_alt_case + b_ref_case + c_alt_ctrl + d_ref_ctrl, 0)                        AS exp_ref_case,
        ((a_alt_case + c_alt_ctrl) * (c_alt_ctrl + d_ref_ctrl)) / 
            NULLIF(a_alt_case + b_ref_case + c_alt_ctrl + d_ref_ctrl, 0)                        AS exp_alt_ctrl,
        ((b_ref_case + d_ref_ctrl) * (c_alt_ctrl + d_ref_ctrl)) / 
            NULLIF(a_alt_case + b_ref_case + c_alt_ctrl + d_ref_ctrl, 0)                        AS exp_ref_ctrl,
        /* Yates-corrected chi-square:  N*(|ad - bc| - N/2)^2 / [(a+b)(c+d)(a+c)(b+d)]  */
        ( (a_alt_case + b_ref_case + c_alt_ctrl + d_ref_ctrl)
          * POWER( ABS(a_alt_case * d_ref_ctrl - b_ref_case * c_alt_ctrl)
                   - ( (a_alt_case + b_ref_case + c_alt_ctrl + d_ref_ctrl) / 2.0 ), 2 )
        ) / NULLIF( (a_alt_case + b_ref_case) * (c_alt_ctrl + d_ref_ctrl)
                    * (a_alt_case + c_alt_ctrl) * (b_ref_case + d_ref_ctrl), 0 )                AS chi_sq
    FROM agg
),

filtered AS (                        -- Apply expected-count and χ² thresholds
    SELECT *
    FROM stats
    WHERE exp_alt_case >= 5
      AND exp_ref_case >= 5
      AND exp_alt_ctrl >= 5
      AND exp_ref_ctrl >= 5
      AND chi_sq >= 29.71679
)

SELECT
    "start",
    "end",
    ROUND(chi_sq, 4) AS chi_squared_score
FROM filtered
ORDER BY chi_sq DESC;