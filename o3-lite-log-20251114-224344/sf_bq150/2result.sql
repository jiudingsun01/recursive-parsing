WITH
-- 1.  TP53 expression (log10-transformed, one value per sample)
expr AS (
    SELECT
        "sample_barcode"                                     AS sample_barcode,
        AVG(LOG(10, "normalized_count"))                     AS log_expr          -- average if multiple aliquots
    FROM TCGA_HG19_DATA_V0.TCGA_HG19_DATA_V0."RNASEQ_GENE_EXPRESSION_UNC_RSEM"
    WHERE "project_short_name" = 'TCGA-BRCA'
      AND "HGNC_gene_symbol"   = 'TP53'
      AND "normalized_count"   > 0
    GROUP BY "sample_barcode"
),

-- 2.  TP53 mutation class per BRCA tumor sample (one class per sample)
mut AS (
    SELECT
        "sample_barcode_tumor"                               AS sample_barcode,
        MIN("Variant_Classification")                        AS mutation_type     -- choose one if multiple
    FROM TCGA_HG19_DATA_V0.TCGA_HG19_DATA_V0."SOMATIC_MUTATION_MC3"
    WHERE "project_short_name" = 'TCGA-BRCA'
      AND "Hugo_Symbol"       = 'TP53'
    GROUP BY "sample_barcode_tumor"
),

-- 3.  Merge expression with mutation class; assign Wild_Type if no TP53 mutation
expr_mut AS (
    SELECT
        e.sample_barcode,
        e.log_expr,
        COALESCE(m.mutation_type, 'Wild_Type')               AS mutation_type
    FROM expr e
    LEFT JOIN mut m
      ON e.sample_barcode = m.sample_barcode
),

-- 4.  Per-mutation-type summary
grp AS (
    SELECT
        mutation_type,
        COUNT(*)                         AS n_j,
        AVG(log_expr)                    AS mean_j
    FROM expr_mut
    GROUP BY mutation_type
),

-- 5.  Grand totals
grand AS (
    SELECT
        COUNT(*)      AS N,
        AVG(log_expr) AS grand_mean
    FROM expr_mut
),

-- 6.  Sum of Squares Between groups
ssb AS (
    SELECT
        SUM(g.n_j * POWER(g.mean_j - gr.grand_mean, 2)) AS ss_between
    FROM grp g
    CROSS JOIN grand gr
),

-- 7.  Sum of Squares Within groups
ssw AS (
    SELECT
        SUM(POWER(em.log_expr - g.mean_j, 2)) AS ss_within
    FROM expr_mut em
    JOIN grp g
      ON em.mutation_type = g.mutation_type
)

-- 8.  Final ANOVA metrics
SELECT
    gr.N                                                           AS TOTAL_SAMPLES,
    (SELECT COUNT(*) FROM grp)                                     AS MUTATION_TYPE_COUNT,
    ROUND(ssb.ss_between / ((SELECT COUNT(*) FROM grp) - 1), 4)    AS MEAN_SQUARE_BETWEEN,
    ROUND(ssw.ss_within / (gr.N - (SELECT COUNT(*) FROM grp)), 4)  AS MEAN_SQUARE_WITHIN,
    ROUND(
        (ssb.ss_between / ((SELECT COUNT(*) FROM grp) - 1)) /
        (ssw.ss_within  / (gr.N - (SELECT COUNT(*) FROM grp))), 4) AS F_STATISTIC
FROM grand gr
CROSS JOIN ssb
CROSS JOIN ssw;