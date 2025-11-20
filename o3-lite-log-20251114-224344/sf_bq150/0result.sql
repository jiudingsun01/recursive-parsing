WITH tp53_expr AS (   -- TP53 expression (log10 transformed) in TCGA-BRCA primary-tumor samples
    SELECT
        e."sample_barcode",
        LOG(10, e."normalized_count")        AS log_expr          -- base-10 log
    FROM TCGA_HG19_DATA_V0.TCGA_HG19_DATA_V0."RNASEQ_GENE_EXPRESSION_UNC_RSEM" e
    WHERE e."project_short_name" = 'TCGA-BRCA'
      AND e."HGNC_gene_symbol"   = 'TP53'
      AND e."normalized_count"   > 0
      AND SUBSTR(e."sample_barcode",14,2) = '01'                  -- primary tumour samples
),
tp53_mut AS (          -- mutation type for TP53 in the same tumour samples
    SELECT
        m."sample_barcode_tumor"          AS sample_barcode,
        MIN(m."Variant_Classification")   AS variant_type        -- one type per sample
    FROM TCGA_HG19_DATA_V0.TCGA_HG19_DATA_V0."SOMATIC_MUTATION_MC3" m
    WHERE m."project_short_name" = 'TCGA-BRCA'
      AND m."Hugo_Symbol"        = 'TP53'
    GROUP BY m."sample_barcode_tumor"
),
combined AS (          -- merge expression with mutation status
    SELECT
        e."sample_barcode",
        e.log_expr,
        COALESCE(t.variant_type, 'Wild_Type') AS mutation_type
    FROM tp53_expr e
    LEFT JOIN tp53_mut t
           ON e."sample_barcode" = t.sample_barcode
),
group_stats AS (       -- per-mutation-type stats
    SELECT
        mutation_type,
        COUNT(*)                  AS n_j,
        AVG(log_expr)             AS mean_j,
        VAR_SAMP(log_expr)        AS var_j
    FROM combined
    GROUP BY mutation_type
),
overall AS (           -- grand totals
    SELECT
        COUNT(*)                      AS N,
        COUNT(DISTINCT mutation_type) AS K,
        AVG(log_expr)                 AS grand_mean
    FROM combined
),
ss_between AS (        -- sum of squares between groups
    SELECT
        SUM(g.n_j * POWER(g.mean_j - o.grand_mean, 2)) AS ssb
    FROM group_stats g
    CROSS JOIN overall o
),
ss_within AS (         -- sum of squares within groups
    SELECT
        SUM((g.n_j - 1) * g.var_j) AS ssw
    FROM group_stats g
),
final AS (             -- ANOVA components
    SELECT
        o.N                                            AS total_samples,
        o.K                                            AS mutation_type_count,
        sb.ssb / (o.K - 1)                             AS mean_square_between,
        sw.ssw / (o.N - o.K)                           AS mean_square_within,
        (sb.ssb / (o.K - 1)) / (sw.ssw / (o.N - o.K))  AS f_statistic
    FROM overall o
    CROSS JOIN ss_between sb
    CROSS JOIN ss_within sw
)
SELECT
    total_samples,
    mutation_type_count,
    ROUND(mean_square_between, 4) AS mean_square_between,
    ROUND(mean_square_within, 4)  AS mean_square_within,
    ROUND(f_statistic, 4)         AS f_statistic
FROM final;