WITH samples AS (
    /* 1.  Keep only samples that have a known super–population */
    SELECT
        "Sample"                  AS sample_id,
        "Super_Population"        AS super_pop
    FROM "_1000_GENOMES"."_1000_GENOMES"."SAMPLE_INFO"
    WHERE "Super_Population" IS NOT NULL
), 

calls_on_chr12 AS (
    /* 2.  Expand every call for variants that are on chromosome 12 */
    SELECT
        v."start",
        v."end",
        f.value:"call_set_name"::STRING              AS sample_id,
        f.value:"genotype"[0]::INT                   AS g0,
        f.value:"genotype"[1]::INT                   AS g1
    FROM "_1000_GENOMES"."_1000_GENOMES"."VARIANTS" v,
         LATERAL FLATTEN(input => v."call") f
    WHERE v."reference_name" = '12'
),

allele_level AS (
    /* 3.  Count reference (allele==0) and alternate (allele>0) copies per sample */
    SELECT
        c."start",
        c."end",
        s.super_pop,
        /* ref allele = allele value 0 */
        (CASE WHEN c.g0 = 0 THEN 1 ELSE 0 END
         + CASE WHEN c.g1 = 0 THEN 1 ELSE 0 END)       AS ref_cnt,
        /* alt allele = any non-ref ( >0 ) allele */
        (CASE WHEN c.g0 > 0 THEN 1 ELSE 0 END
         + CASE WHEN c.g1 > 0 THEN 1 ELSE 0 END)       AS alt_cnt
    FROM calls_on_chr12 c
    JOIN samples s
      ON s.sample_id = c.sample_id
    WHERE c.g0 IS NOT NULL
      AND c.g1 IS NOT NULL
      AND c.g0 <> -1
      AND c.g1 <> -1
),

contingency AS (
    /* 4.  Build 2×2 allele count table:  
            a = ref cases (EAS)
            b = ref controls (non-EAS)
            c = alt cases
            d = alt controls
    */
    SELECT
        "start",
        "end",
        SUM(CASE WHEN super_pop = 'EAS' THEN ref_cnt ELSE 0 END) AS a,
        SUM(CASE WHEN super_pop <> 'EAS' THEN ref_cnt ELSE 0 END) AS b,
        SUM(CASE WHEN super_pop = 'EAS' THEN alt_cnt ELSE 0 END) AS c,
        SUM(CASE WHEN super_pop <> 'EAS' THEN alt_cnt ELSE 0 END) AS d
    FROM allele_level
    GROUP BY "start", "end"
),

stats AS (
    /* 5.  Compute totals and expected counts; keep rows with every expected ≥ 5 */
    SELECT
        *,
        (a + b + c + d)                            AS n,
        (a + b)                                    AS col_ref,
        (c + d)                                    AS col_alt,
        (a + c)                                    AS row_cases,
        (b + d)                                    AS row_ctrl
    FROM contingency
),

chi_sq_calc AS (
    /* 6.  Yates-corrected chi-squared statistic */
    SELECT
        "start",
        "end",
        -- Apply Yates’s correction only when all expected counts ≥ 5
        CASE
            WHEN LEAST( (row_cases*col_ref)/n,
                        (row_cases*col_alt)/n,
                        (row_ctrl*col_ref)/n,
                        (row_ctrl*col_alt)/n ) >= 5
            THEN
              (POWER(ABS(a*d - b*c) - (n/2.0), 2) * n) /
              ((a+b)*(c+d)*(a+c)*(b+d))
        END AS chi_squared
    FROM stats
)

SELECT
    "start",
    "end",
    ROUND(chi_squared, 5) AS chi_squared
FROM chi_sq_calc
WHERE chi_squared IS NOT NULL
  AND chi_squared >= 29.71679
ORDER BY chi_squared DESC;