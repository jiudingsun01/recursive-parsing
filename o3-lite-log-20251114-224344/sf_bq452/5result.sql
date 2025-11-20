WITH samples AS (
    /* 1. Tag every sample as CASE (EAS) or CONTROL (non-EAS) */
    SELECT
        "Sample"                                                AS sample_id,
        CASE WHEN "Super_Population" = 'EAS'
             THEN 'CASE'
             ELSE 'CONTROL'
        END                                                     AS group_type
    FROM _1000_GENOMES._1000_GENOMES."SAMPLE_INFO"
), 

variant_calls AS (
    /* 2. Keep only chromosome 12 and explode the per-sample calls */
    SELECT
        v."start",
        v."end",
        f.value:"call_set_name"::STRING                         AS sample_id,
        f.value:"genotype"[0]::INT                              AS g0,
        f.value:"genotype"[1]::INT                              AS g1
    FROM _1000_GENOMES._1000_GENOMES."VARIANTS" v,
         LATERAL FLATTEN(input => v."call") f
    WHERE v."reference_name" = '12'
),

per_sample_alleles AS (
    /* 3. Translate each diploid genotype into REF and ALT allele counts */
    SELECT
        vc."start",
        vc."end",
        s.group_type,
        /* Count reference (allele code 0) and alternate (non-zero, non-missing) alleles */
        (CASE WHEN vc.g0 != -1 AND vc.g0 = 0 THEN 1 ELSE 0 END +
         CASE WHEN vc.g1 != -1 AND vc.g1 = 0 THEN 1 ELSE 0 END) AS ref_cnt,
        (CASE WHEN vc.g0 != -1 AND vc.g0 <> 0 THEN 1 ELSE 0 END +
         CASE WHEN vc.g1 != -1 AND vc.g1 <> 0 THEN 1 ELSE 0 END) AS alt_cnt
    FROM variant_calls vc
    JOIN samples s
      ON vc.sample_id = s.sample_id
),

allele_counts AS (
    /* 4. Aggregate allele counts per variant and group (CASE / CONTROL) */
    SELECT
        "start",
        "end",
        group_type,
        SUM(ref_cnt) AS ref_count,
        SUM(alt_cnt) AS alt_count
    FROM per_sample_alleles
    GROUP BY "start", "end", group_type
),

pivot_counts AS (
    /* 5. Pivot CASE vs CONTROL counts into single rows per variant */
    SELECT
        ac."start",
        ac."end",
        COALESCE(SUM(CASE WHEN ac.group_type = 'CASE'    THEN ac.ref_count END), 0) AS case_ref,
        COALESCE(SUM(CASE WHEN ac.group_type = 'CASE'    THEN ac.alt_count END), 0) AS case_alt,
        COALESCE(SUM(CASE WHEN ac.group_type = 'CONTROL' THEN ac.ref_count END), 0) AS ctrl_ref,
        COALESCE(SUM(CASE WHEN ac.group_type = 'CONTROL' THEN ac.alt_count END), 0) AS ctrl_alt
    FROM allele_counts ac
    GROUP BY ac."start", ac."end"
),

expected AS (
    /* 6. Calculate marginal and expected counts */
    SELECT
        pc.*,
        (pc.case_ref + pc.case_alt)                                    AS case_total,
        (pc.ctrl_ref + pc.ctrl_alt)                                    AS ctrl_total,
        (pc.case_ref + pc.ctrl_ref)                                    AS ref_total,
        (pc.case_alt + pc.ctrl_alt)                                    AS alt_total,
        (pc.case_ref + pc.case_alt + pc.ctrl_ref + pc.ctrl_alt)        AS grand_total
    FROM pivot_counts pc
),

validated AS (
    /* 7. Compute expected counts and filter variants with all expected ≥ 5 */
    SELECT
        *,
        (case_total * ref_total)  / grand_total::FLOAT  AS exp_case_ref,
        (case_total * alt_total)  / grand_total::FLOAT  AS exp_case_alt,
        (ctrl_total * ref_total)  / grand_total::FLOAT  AS exp_ctrl_ref,
        (ctrl_total * alt_total)  / grand_total::FLOAT  AS exp_ctrl_alt
    FROM expected
    WHERE grand_total > 0
      AND (case_total * ref_total)  / grand_total >= 5
      AND (case_total * alt_total)  / grand_total >= 5
      AND (ctrl_total * ref_total)  / grand_total >= 5
      AND (ctrl_total * alt_total)  / grand_total >= 5
),

chi_sq AS (
    /* 8. Yates-corrected chi-squared statistic for 2×2 table */
    SELECT
        "start",
        "end",
        (
            POWER(ABS(case_ref  - exp_case_ref )  - 0.5, 2) / exp_case_ref  +
            POWER(ABS(case_alt  - exp_case_alt )  - 0.5, 2) / exp_case_alt  +
            POWER(ABS(ctrl_ref  - exp_ctrl_ref )  - 0.5, 2) / exp_ctrl_ref  +
            POWER(ABS(ctrl_alt  - exp_ctrl_alt )  - 0.5, 2) / exp_ctrl_alt
        ) AS chi_squared
    FROM validated
)

SELECT
    "start",
    "end",
    ROUND(chi_squared, 4) AS chi_squared_score
FROM chi_sq
WHERE chi_squared >= 29.71679
ORDER BY chi_squared DESC;