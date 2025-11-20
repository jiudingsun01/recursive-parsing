WITH sample_pop AS (          -- 1.  Identify cases (EAS) and controls (all others)
    SELECT 
        "Sample"                             AS sample_id,
        CASE WHEN "Super_Population" = 'EAS' THEN 1 ELSE 0 END AS is_case
    FROM "_1000_GENOMES"."_1000_GENOMES"."SAMPLE_INFO"
),

allele_counts AS (            -- 2.  Count reference / alternate alleles per variant for cases & controls
    SELECT
        v."start"  AS start_pos,
        v."end"    AS end_pos,

        /* a)  Case – alternate, b) Case – reference */
        SUM( CASE WHEN sp.is_case = 1 THEN 
                    (CASE WHEN f.value:"genotype"[0]::INTEGER = 0 THEN 0 ELSE 1 END)
                  + (CASE WHEN f.value:"genotype"[1]::INTEGER = 0 THEN 0 ELSE 1 END)
                  ELSE 0 END )                                            AS a_case_alt,

        SUM( CASE WHEN sp.is_case = 1 THEN 
                    (CASE WHEN f.value:"genotype"[0]::INTEGER = 0 THEN 1 ELSE 0 END)
                  + (CASE WHEN f.value:"genotype"[1]::INTEGER = 0 THEN 1 ELSE 0 END)
                  ELSE 0 END )                                            AS b_case_ref,

        /* c)  Control – alternate, d) Control – reference */
        SUM( CASE WHEN sp.is_case = 0 THEN 
                    (CASE WHEN f.value:"genotype"[0]::INTEGER = 0 THEN 0 ELSE 1 END)
                  + (CASE WHEN f.value:"genotype"[1]::INTEGER = 0 THEN 0 ELSE 1 END)
                  ELSE 0 END )                                            AS c_ctrl_alt,

        SUM( CASE WHEN sp.is_case = 0 THEN 
                    (CASE WHEN f.value:"genotype"[0]::INTEGER = 0 THEN 1 ELSE 0 END)
                  + (CASE WHEN f.value:"genotype"[1]::INTEGER = 0 THEN 1 ELSE 0 END)
                  ELSE 0 END )                                            AS d_ctrl_ref
    FROM "_1000_GENOMES"."_1000_GENOMES"."VARIANTS" v,
         LATERAL FLATTEN(INPUT => v."call") f
    JOIN sample_pop sp
      ON sp.sample_id = f.value:"call_set_name"::STRING
    WHERE v."reference_name" = '12'       -- Only chromosome 12
    GROUP BY 
        v."start",
        v."end"
),

chi_raw AS (                  -- 3.  Prepare totals needed for chi-squared with Yates correction
    SELECT
        start_pos,
        end_pos,
        a_case_alt,
        b_case_ref,
        c_ctrl_alt,
        d_ctrl_ref,

        (a_case_alt + b_case_ref)                AS row_case,
        (c_ctrl_alt + d_ctrl_ref)                AS row_ctrl,
        (a_case_alt + c_ctrl_alt)                AS col_alt,
        (b_case_ref + d_ctrl_ref)                AS col_ref,
        (a_case_alt + b_case_ref + c_ctrl_alt + d_ctrl_ref)  AS N
    FROM allele_counts
),

chi_calc AS (                 -- 4.  Compute expected counts & chi-squared statistic (Yates corrected)
    SELECT
        start_pos,
        end_pos,
        a_case_alt,
        b_case_ref,
        c_ctrl_alt,
        d_ctrl_ref,
        row_case,
        row_ctrl,
        col_alt,
        col_ref,
        N,

        /* Expected counts */
        (row_case * col_alt)  / CAST(N AS FLOAT) AS exp_a,
        (row_case * col_ref)  / CAST(N AS FLOAT) AS exp_b,
        (row_ctrl * col_alt)  / CAST(N AS FLOAT) AS exp_c,
        (row_ctrl * col_ref)  / CAST(N AS FLOAT) AS exp_d
    FROM chi_raw
),

results AS (                   -- 5.  Keep variants with all expected counts ≥ 5; compute chi-square
    SELECT
        start_pos,
        end_pos,

        /* Yates-corrected chi-square for 2×2 table */
        CASE
            WHEN LEAST(exp_a, exp_b, exp_c, exp_d) < 5 THEN NULL
            ELSE
                ( N * POWER( ABS(a_case_alt * d_ctrl_ref - b_case_ref * c_ctrl_alt) - (N / 2.0), 2 )
                  / ( row_case * row_ctrl * col_alt * col_ref ) )
        END AS chi_sq
    FROM chi_calc
)

-- 6.  Return top variants with chi-square ≥ 29.71679
SELECT
    start_pos AS "start",
    end_pos   AS "end",
    ROUND(chi_sq, 5) AS "chi_squared"
FROM results
WHERE chi_sq IS NOT NULL
  AND chi_sq >= 29.71679
ORDER BY chi_sq DESC;