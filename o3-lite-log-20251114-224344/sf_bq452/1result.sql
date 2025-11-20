WITH sample_sp AS (         -- 1.  Sample → super-population look-up
    SELECT
        "Sample"                     AS sample_id,
        "Super_Population"
    FROM "_1000_GENOMES"."_1000_GENOMES"."SAMPLE_INFO"
),    
variant_alleles AS (        -- 2.  Expand every call, turn genotypes into ref / alt allele counts
    SELECT
        v."start",
        v."end",
        sp."Super_Population",
        /* two alleles per genotype → count ref (0) and alt (>0) copies                */
        (CASE WHEN c.value:"genotype"[0]::INT = 0 THEN 1 ELSE 0 END) +
        (CASE WHEN c.value:"genotype"[1]::INT = 0 THEN 1 ELSE 0 END)   AS ref_cnt,
        (CASE WHEN c.value:"genotype"[0]::INT > 0 THEN 1 ELSE 0 END) +
        (CASE WHEN c.value:"genotype"[1]::INT > 0 THEN 1 ELSE 0 END)   AS alt_cnt
    FROM "_1000_GENOMES"."_1000_GENOMES"."VARIANTS" v
         , LATERAL FLATTEN(INPUT => v."call") c
         JOIN sample_sp sp
               ON sp.sample_id = c.value:"call_set_name"::STRING
    WHERE v."reference_name" = '12'          -- chromosome 12 only
),    
allele_totals AS (          -- 3.  Sum allele counts for cases (EAS) vs controls (others)
    SELECT
        "start",
        "end",
        /* a = alt alleles in cases (EAS)         */
        SUM(IFF("Super_Population" = 'EAS', alt_cnt, 0))                          AS a,
        /* b = ref alleles in cases (EAS)         */
        SUM(IFF("Super_Population" = 'EAS', ref_cnt, 0))                          AS b,
        /* c = alt alleles in controls (non-EAS)  */
        SUM(IFF("Super_Population" <> 'EAS' OR "Super_Population" IS NULL,
                alt_cnt, 0))                                                      AS c,
        /* d = ref alleles in controls (non-EAS)  */
        SUM(IFF("Super_Population" <> 'EAS' OR "Super_Population" IS NULL,
                ref_cnt, 0))                                                      AS d
    FROM variant_alleles
    GROUP BY "start", "end"
),    
chi_prep AS (               -- 4.  Prepare marginal and expected counts
    SELECT
        "start",
        "end",
        a, b, c, d,
        (a + b)                         AS case_tot,
        (c + d)                         AS ctrl_tot,
        (a + c)                         AS alt_tot,
        (b + d)                         AS ref_tot,
        (a + b + c + d)                 AS grand_tot
    FROM allele_totals
),    
chi_calc AS (               -- 5.  Calculate chi-square with Yates’s correction
    SELECT
        "start",
        "end",
        /* Expected counts */
        (case_tot * alt_tot)  / grand_tot          AS ea,
        (case_tot * ref_tot)  / grand_tot          AS eb,
        (ctrl_tot * alt_tot)  / grand_tot          AS ec,
        (ctrl_tot * ref_tot)  / grand_tot          AS ed,
        a, b, c, d
    FROM chi_prep
    WHERE grand_tot > 0
),    
filtered AS (               -- 6.  Keep variants whose every expected cell ≥ 5
    SELECT
        "start",
        "end",
        /* Yates-corrected chi-square statistic */
        (
            POWER(ABS(a  - ea) - 0.5, 2) / ea +
            POWER(ABS(b  - eb) - 0.5, 2) / eb +
            POWER(ABS(c  - ec) - 0.5, 2) / ec +
            POWER(ABS(d  - ed) - 0.5, 2) / ed
        )                                   AS chi_sq
    FROM chi_calc
    WHERE ea >= 5
      AND eb >= 5
      AND ec >= 5
      AND ed >= 5
)
-- 7.  Return top variants with chi-square ≥ 29.71679
SELECT
    "start" AS "start_position",
    "end"   AS "end_position",
    ROUND(chi_sq, 5) AS "chi_squared"
FROM filtered
WHERE chi_sq >= 29.71679
ORDER BY chi_sq DESC;