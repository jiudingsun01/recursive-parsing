WITH sample_super AS (
    /* 1.  Map every call-set / sample name to its super population                        */
    SELECT
        "Sample"                    AS sample_id,
        "Super_Population"          AS super_pop
    FROM "_1000_GENOMES"."_1000_GENOMES"."SAMPLE_INFO"
), calls_on_chr12 AS (
    /* 2.  Explode the call array for variants that are on chromosome 12                   */
    SELECT
        v."start",
        v."end",
        f.value:"call_set_name"::STRING               AS sample_id,
        f.value:"genotype"                           AS gt
    FROM "_1000_GENOMES"."_1000_GENOMES"."VARIANTS" v,
         LATERAL FLATTEN( INPUT => v."call") f
    WHERE v."reference_name" = '12'
), allele_by_group AS (
    /* 3.  Count alt and ref alleles for every variant separately in CASE vs CONTROL       */
    SELECT
        c."start",
        c."end",
        CASE WHEN s.super_pop = 'EAS' THEN 'CASE' ELSE 'CONTROL' END   AS grp,
        /* number of alternative alleles for this sample (0, 1, 2) */
        (CASE WHEN c.gt[0]::INT IS NULL THEN 0 WHEN c.gt[0]::INT = 0 THEN 0 ELSE 1 END +
         CASE WHEN c.gt[1] IS NULL          THEN 0 WHEN c.gt[1]::INT = 0 THEN 0 ELSE 1 END)  AS alt_cnt,
        /* total alleles recorded (0,1,2)  – treat missing as 0                              */
        (CASE WHEN c.gt[0] IS NULL THEN 0 ELSE 1 END +
         CASE WHEN c.gt[1] IS NULL THEN 0 ELSE 1 END)                                        AS tot_cnt
    FROM calls_on_chr12  c
    JOIN sample_super    s
      ON c.sample_id = s.sample_id
), summed AS (
    /* 4.  Aggregate to obtain allele counts per variant per group                        */
    SELECT
        "start",
        "end",
        grp,
        SUM(alt_cnt)                          AS alt_alleles,
        SUM(tot_cnt) - SUM(alt_cnt)           AS ref_alleles
    FROM allele_by_group
    GROUP BY "start", "end", grp
), pivoted AS (
    /* 5.  Bring CASE / CONTROL counts into the same row                                   */
    SELECT
        "start",
        "end",
        COALESCE(MAX(CASE WHEN grp = 'CASE'    THEN alt_alleles END),0) AS a,   /* cases – alt */
        COALESCE(MAX(CASE WHEN grp = 'CASE'    THEN ref_alleles END),0) AS b,   /* cases – ref */
        COALESCE(MAX(CASE WHEN grp = 'CONTROL' THEN alt_alleles END),0) AS c,   /* ctrls – alt */
        COALESCE(MAX(CASE WHEN grp = 'CONTROL' THEN ref_alleles END),0) AS d    /* ctrls – ref */
    FROM summed
    GROUP BY "start", "end"
), stats AS (
    /* 6.  Compute Yates-corrected χ², plus expected counts to filter on                   */
    SELECT
        "start",
        "end",
        a, b, c, d,
        /* totals */
        (a+b+c+d)                                           AS n,
        /* Yates-corrected χ² for 2×2 table:  n*(|ad−bc|−n/2)^2 / [(a+b)(c+d)(a+c)(b+d)]   */
        CASE 
            WHEN (a+b) = 0 OR (c+d) = 0 OR (a+c) = 0 OR (b+d) = 0 THEN NULL
            ELSE
                ( (a+b+c+d) * POWER( ABS(a*d - b*c) - ((a+b+c+d)/2.0) , 2 )
                  / ( (a+b)*(c+d)*(a+c)*(b+d) )
                )
        END                                                AS chi_sq,
        /* expected counts for each cell                                                       */
        (a+c)*(a+b)/(a+b+c+d)  AS exp_alt_case,
        (b+d)*(a+b)/(a+b+c+d)  AS exp_ref_case,
        (a+c)*(c+d)/(a+b+c+d)  AS exp_alt_ctrl,
        (b+d)*(c+d)/(a+b+c+d)  AS exp_ref_ctrl
    FROM pivoted
)
SELECT
    "start",
    "end",
    ROUND(chi_sq,4)  AS chi_squared_score
FROM stats
WHERE chi_sq IS NOT NULL
  AND chi_sq >= 29.71679
  /* ensure each expected count ≥ 5 (Yates’ requirement)                                     */
  AND exp_alt_case  >= 5
  AND exp_ref_case  >= 5
  AND exp_alt_ctrl  >= 5
  AND exp_ref_ctrl  >= 5
ORDER BY chi_squared_score DESC;