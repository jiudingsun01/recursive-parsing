WITH expr AS (
    /* 1.  Retrieve TP53 expression (log10-transformed) in TCGA-BRCA samples */
    SELECT
        "sample_barcode",
        LN("normalized_count") / LN(10)          AS log_expr   -- log10 transformation
    FROM "TCGA_HG19_DATA_V0"."TCGA_HG19_DATA_V0"."RNASEQ_GENE_EXPRESSION_UNC_RSEM"
    WHERE "project_short_name" = 'TCGA-BRCA'
      AND "HGNC_gene_symbol"   = 'TP53'
      AND "normalized_count"   > 0
),    
mut AS (
    /* 2.  Mutation classification for TP53 per tumor sample in TCGA-BRCA */
    SELECT
        "sample_barcode_tumor"                  AS sample_barcode,
        MIN("Variant_Classification")           AS mutation_type   -- choose one if multiple
    FROM "TCGA_HG19_DATA_V0"."TCGA_HG19_DATA_V0"."SOMATIC_MUTATION_MC3"
    WHERE "project_short_name" = 'TCGA-BRCA'
      AND "Hugo_Symbol"        = 'TP53'
    GROUP BY "sample_barcode_tumor"
),
combined AS (
    /* 3.  Merge expression with mutation info; samples without mutation => Wild_Type */
    SELECT
        e."sample_barcode",
        e.log_expr,
        COALESCE(m.mutation_type, 'Wild_Type') AS mutation_type
    FROM expr e
    LEFT JOIN mut m
      ON e."sample_barcode" = m.sample_barcode
),
group_stats AS (
    /* 4.  Per-mutation-type counts and means */
    SELECT
        mutation_type,
        COUNT(*)              AS n_j,
        AVG(log_expr)         AS mean_j
    FROM combined
    GROUP BY mutation_type
),
grand_stats AS (
    /* 5.  Overall totals and grand mean */
    SELECT
        COUNT(*)                         AS N,
        AVG(log_expr)                    AS grand_mean,
        COUNT(DISTINCT mutation_type)    AS k
    FROM combined
),
ssb AS (
    /* 6.  Sum of Squares Between groups */
    SELECT
        SUM(gs.n_j * POWER(gs.mean_j - gr.grand_mean, 2)) AS ssb
    FROM group_stats gs
    CROSS JOIN grand_stats gr
),
ssw AS (
    /* 7.  Sum of Squares Within groups */
    SELECT
        SUM(POWER(c.log_expr - gs.mean_j, 2)) AS ssw
    FROM combined c
    JOIN group_stats gs
      ON c.mutation_type = gs.mutation_type
),
anova AS (
    /* 8.  Compute Mean Squares and F-statistic */
    SELECT
        gr.N                              AS total_samples,
        gr.k                              AS num_mutation_types,
        sb.ssb / (gr.k - 1)               AS ms_between,
        sw.ssw / (gr.N - gr.k)            AS ms_within,
        (sb.ssb / (gr.k - 1)) / (sw.ssw / (gr.N - gr.k)) AS f_statistic
    FROM grand_stats gr
    CROSS JOIN ssb sb
    CROSS JOIN ssw sw
)
SELECT
    total_samples,
    num_mutation_types,
    ROUND(ms_between, 4)  AS mean_square_between,
    ROUND(ms_within, 4)   AS mean_square_within,
    ROUND(f_statistic, 4) AS f_statistic
FROM anova;