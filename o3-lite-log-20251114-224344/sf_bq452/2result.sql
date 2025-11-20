WITH sample_groups AS (   -- mark every sample as CASE (EAS) or CONTROL (non-EAS)
    SELECT
        "Sample"                                              AS sample_name,
        CASE WHEN "Super_Population" = 'EAS'
             THEN 'CASE'
             ELSE 'CONTROL'
        END                                                   AS grp
    FROM _1000_GENOMES._1000_GENOMES.SAMPLE_INFO
), 

-- 1.  Expand every variant’s calls, keep only chr12, attach the CASE/CONTROL label,
--    and count reference / alternate alleles per variant per group.
variant_allele_counts AS (
    SELECT
        v."start",
        v."end",
        sg.grp,
        /* count alternate alleles (value 1) in each diploid genotype */
        SUM(  IFF( f.value:"genotype"[0]::INT = 1 , 1 , 0 )
            + IFF( f.value:"genotype"[1]::INT = 1 , 1 , 0 ) )               AS alt_cnt,
        /* each non-missing genotype contributes two alleles            */
        COUNT(*) * 2
          - SUM(  IFF( f.value:"genotype"[0]::INT = 1 , 1 , 0 )
                + IFF( f.value:"genotype"[1]::INT = 1 , 1 , 0 ) )           AS ref_cnt
    FROM _1000_GENOMES._1000_GENOMES.VARIANTS                AS v
         , LATERAL FLATTEN( INPUT => v."call" )              AS f
         JOIN sample_groups           AS sg
           ON sg.sample_name = f.value:"call_set_name"::STRING
    WHERE v."reference_name" = '12'
    GROUP BY v."start", v."end", sg.grp
),

-- 2.  Build the 2×2 contingency table (CASE vs CONTROL, ALT vs REF)
contingency AS (
    SELECT
        "start",
        "end",
        COALESCE( MAX(CASE WHEN grp = 'CASE'    THEN alt_cnt END), 0 ) AS case_alt,
        COALESCE( MAX(CASE WHEN grp = 'CASE'    THEN ref_cnt END), 0 ) AS case_ref,
        COALESCE( MAX(CASE WHEN grp = 'CONTROL' THEN alt_cnt END), 0 ) AS ctrl_alt,
        COALESCE( MAX(CASE WHEN grp = 'CONTROL' THEN ref_cnt END), 0 ) AS ctrl_ref
    FROM variant_allele_counts
    GROUP BY "start", "end"
),

-- 3.  Calculate expected counts and Yates-corrected chi-squared statistic
chi2 AS (
    SELECT
        "start",
        "end",
        case_alt,
        case_ref,
        ctrl_alt,
        ctrl_ref,
        /* totals */
        (case_alt + case_ref + ctrl_alt + ctrl_ref)                    AS n_tot,
        (case_alt + case_ref)                                          AS row_case,
        (ctrl_alt + ctrl_ref)                                          AS row_ctrl,
        (case_alt + ctrl_alt)                                          AS col_alt,
        (case_ref + ctrl_ref)                                          AS col_ref
    FROM contingency
), stats AS (
    SELECT
        "start",
        "end",
        /* expected cell counts */
        row_case * col_alt / n_tot  AS exp_case_alt,
        row_case * col_ref / n_tot  AS exp_case_ref,
        row_ctrl * col_alt / n_tot  AS exp_ctrl_alt,
        row_ctrl * col_ref / n_tot  AS exp_ctrl_ref,
        /* Yates continuity-corrected chi-squared for 2×2 table */
        ( n_tot * POWER( ABS( case_alt * ctrl_ref - case_ref * ctrl_alt ) - n_tot / 2.0 , 2 )
          / ( row_case * row_ctrl * col_alt * col_ref ) )             AS chi_squared
    FROM chi2
)

SELECT
    "start",
    "end",
    ROUND(chi_squared, 4) AS chi_squared
FROM stats
WHERE exp_case_alt  >= 5
  AND exp_case_ref  >= 5
  AND exp_ctrl_alt  >= 5
  AND exp_ctrl_ref  >= 5       -- ensure all expected counts ≥ 5
  AND chi_squared   >= 29.71679
ORDER BY chi_squared DESC;