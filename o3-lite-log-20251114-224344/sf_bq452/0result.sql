WITH sample_groups AS (  -- identify cases (EAS) and controls (others)
    SELECT
        "Sample"                                                             AS "SAMPLE_NAME",
        CASE WHEN "Super_Population" = 'EAS' THEN 'CASE' ELSE 'CONTROL' END AS "GRP"
    FROM "_1000_GENOMES"."_1000_GENOMES"."SAMPLE_INFO"
),

allele_level AS (        -- one row per (variant, sample) with allele counts
    SELECT
        v."start"  AS "POS_START",
        v."end"    AS "POS_END",
        sg."GRP",
        /* count ALT alleles (non-zero genotype index) and REF alleles (zero) */
        NVL(IFF(TO_NUMBER(f.value:"genotype"[0]) > 0, 1, 0), 0)
          + NVL(IFF(TO_NUMBER(f.value:"genotype"[1]) > 0, 1, 0), 0)          AS "ALT_ALLELES",
        NVL(IFF(TO_NUMBER(f.value:"genotype"[0]) = 0, 1, 0), 0)
          + NVL(IFF(TO_NUMBER(f.value:"genotype"[1]) = 0, 1, 0), 0)          AS "REF_ALLELES"
    FROM "_1000_GENOMES"."_1000_GENOMES"."VARIANTS" v
         , LATERAL FLATTEN(input => v."call") f
         JOIN sample_groups sg
           ON sg."SAMPLE_NAME" = f.value:"call_set_name"::STRING
    WHERE v."reference_name" = '12'  -- chromosome 12 only
),

variant_group_totals AS (  -- allele totals per variant per group
    SELECT
        "POS_START",
        "POS_END",
        "GRP",
        SUM("ALT_ALLELES") AS "ALT_CT",
        SUM("REF_ALLELES") AS "REF_CT"
    FROM allele_level
    GROUP BY "POS_START", "POS_END", "GRP"
),

variant_2x2 AS (          -- build 2×2 contingency table a,b,c,d
    SELECT
        "POS_START",
        "POS_END",
        SUM(CASE WHEN "GRP" = 'CASE'    THEN "ALT_CT" ELSE 0 END) AS a,
        SUM(CASE WHEN "GRP" = 'CASE'    THEN "REF_CT" ELSE 0 END) AS b,
        SUM(CASE WHEN "GRP" = 'CONTROL' THEN "ALT_CT" ELSE 0 END) AS c,
        SUM(CASE WHEN "GRP" = 'CONTROL' THEN "REF_CT" ELSE 0 END) AS d
    FROM variant_group_totals
    GROUP BY "POS_START", "POS_END"
),

stats AS (                 -- derive expected counts
    SELECT
        "POS_START",
        "POS_END",
        a, b, c, d,
        (a + b + c + d)                                    AS N,
        (a + c)                                            AS total_alt,
        (b + d)                                            AS total_ref,
        (a + b)                                            AS total_case,
        (c + d)                                            AS total_control,
        ((a + c) * (a + b)) / NULLIF(a + b + c + d, 0)     AS exp_alt_case,
        ((b + d) * (a + b)) / NULLIF(a + b + c + d, 0)     AS exp_ref_case,
        ((a + c) * (c + d)) / NULLIF(a + b + c + d, 0)     AS exp_alt_ctrl,
        ((b + d) * (c + d)) / NULLIF(a + b + c + d, 0)     AS exp_ref_ctrl
    FROM variant_2x2
),

chi_squared AS (           -- apply Yates’s continuity-corrected χ²
    SELECT
        "POS_START",
        "POS_END",
        ROUND(
            POWER(ABS(a * d - b * c) - (0.5 * N), 2) * N
            / NULLIF( (a + b) * (c + d) * (a + c) * (b + d), 0)
        , 5)                                                 AS chi_sq
    FROM stats
    WHERE exp_alt_case  >= 5
      AND exp_ref_case  >= 5
      AND exp_alt_ctrl  >= 5
      AND exp_ref_ctrl  >= 5
)

SELECT
    "POS_START" AS "START_POSITION",
    "POS_END"   AS "END_POSITION",
    chi_sq      AS "CHI_SQUARED_SCORE"
FROM chi_squared
WHERE chi_sq >= 29.71679
ORDER BY chi_sq DESC;