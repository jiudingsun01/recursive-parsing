WITH
/* 1.  Log10-transformed TP53 RNA-Seq expression values ----------------------*/
expr AS (
    SELECT
        "sample_barcode",
        LOG(10, "normalized_count")              AS log_expr          -- log10
    FROM TCGA_HG19_DATA_V0.TCGA_HG19_DATA_V0."RNASEQ_GENE_EXPRESSION_UNC_RSEM"
    WHERE "project_short_name" = 'TCGA-BRCA'
      AND "HGNC_gene_symbol" = 'TP53'
      AND "normalized_count" IS NOT NULL
      AND "normalized_count" > 0
),
/* 2.  TP53 mutation types per sample ---------------------------------------*/
mut_raw AS (
    SELECT
        "sample_barcode_tumor"                   AS sample_barcode,
        "Variant_Classification"                 AS var_class
    FROM TCGA_HG19_DATA_V0.TCGA_HG19_DATA_V0."SOMATIC_MUTATION_MC3"
    WHERE "project_short_name" = 'TCGA-BRCA'
      AND "Hugo_Symbol" = 'TP53'
),
mut AS (
    SELECT
        sample_barcode,
        CASE
            WHEN COUNT(DISTINCT var_class) = 1 THEN MIN(var_class)
            ELSE 'Multiple_Hits'
        END                                       AS mutation_type
    FROM mut_raw
    GROUP BY sample_barcode
),
/* 3.  Merge expression with mutation status --------------------------------*/
comb AS (
    SELECT
        e."sample_barcode",
        e.log_expr,
        COALESCE(m.mutation_type, 'Wild_Type')    AS mutation_type
    FROM expr e
    LEFT JOIN mut m
      ON e."sample_barcode" = m.sample_barcode
),
/* 4.  Group statistics -----------------------------------------------------*/
grp_stats AS (
    SELECT
        mutation_type,
        COUNT(*)                                  AS n_group,
        AVG(log_expr)                             AS mean_expr
    FROM comb
    GROUP BY mutation_type
),
grand AS (
    SELECT
        COUNT(*)                                  AS total_n,
        AVG(log_expr)                             AS grand_mean
    FROM comb
),
/* 5.  Sum of Squares Between & Within --------------------------------------*/
ss_between AS (
    SELECT
        SUM(s.n_group * POWER(s.mean_expr - g.grand_mean, 2)) AS ssb
    FROM grp_stats s, grand g
),
ss_within AS (
    SELECT
        SUM(POWER(c.log_expr - s.mean_expr, 2)) AS ssw
    FROM comb c
    JOIN grp_stats s
      ON c.mutation_type = s.mutation_type
),
anova_vals AS (
    SELECT
        g.total_n                                                     AS N,
        (SELECT COUNT(*) FROM grp_stats)                              AS k,
        sb.ssb                                                        AS ssb,
        sw.ssw                                                        AS ssw
    FROM grand g, ss_between sb, ss_within sw
),
calc AS (
    SELECT
        N,
        k,
        ssb,
        ssw,
        k - 1                                                         AS df_between,
        N - k                                                         AS df_within,
        ssb / NULLIF(k - 1,0)                                         AS ms_between,
        ssw / NULLIF(N - k,0)                                         AS ms_within
    FROM anova_vals
)
SELECT
    N                                AS "TOTAL_SAMPLES",
    k                                AS "NUM_MUTATION_TYPES",
    ROUND(ms_between, 4)             AS "MEAN_SQUARE_BETWEEN",
    ROUND(ms_within, 4)              AS "MEAN_SQUARE_WITHIN",
    ROUND(ms_between / ms_within,4)  AS "F_STATISTIC"
FROM calc;