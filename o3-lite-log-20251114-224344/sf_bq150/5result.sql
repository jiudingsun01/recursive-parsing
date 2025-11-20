WITH expression AS (
    -- TP53 RNA-Seq expression (log10-transformed) for TCGA-BRCA samples
    SELECT
        "sample_barcode"                              AS sample_barcode,
        LOG(10, "normalized_count")                   AS log_expr
    FROM TCGA_HG19_DATA_V0.TCGA_HG19_DATA_V0."RNASEQ_GENE_EXPRESSION_UNC_RSEM"
    WHERE "project_short_name" = 'TCGA-BRCA'
      AND "HGNC_gene_symbol"  = 'TP53'
      AND "normalized_count"  > 0
), 
mut AS (
    -- TP53 somatic mutations in the same TCGA-BRCA samples
    SELECT
        "sample_barcode_tumor"   AS sample_barcode,
        "Variant_Classification" AS variant_class
    FROM TCGA_HG19_DATA_V0.TCGA_HG19_DATA_V0."SOMATIC_MUTATION_MC3"
    WHERE "project_short_name" = 'TCGA-BRCA'
      AND "Hugo_Symbol"        = 'TP53'
), 
mut_type AS (
    -- Assign one mutation type per sample (lexicographically smallest if multiple)
    SELECT
        sample_barcode,
        MIN(variant_class) AS mutation_type
    FROM mut
    GROUP BY sample_barcode
), 
combined AS (
    -- Merge expression with mutation status; non-mutated samples labeled 'Wild_Type'
    SELECT
        e.sample_barcode,
        e.log_expr,
        COALESCE(m.mutation_type, 'Wild_Type') AS mutation_type
    FROM expression e
    LEFT JOIN mut_type m
      ON e.sample_barcode = m.sample_barcode
), 
overall_stats AS (
    SELECT
        COUNT(*)                      AS N,
        COUNT(DISTINCT mutation_type) AS k,
        AVG(log_expr)                 AS grand_mean
    FROM combined
), 
group_stats AS (
    SELECT
        mutation_type,
        COUNT(*)      AS n_j,
        AVG(log_expr) AS mean_j
    FROM combined
    GROUP BY mutation_type
), 
ssb AS (
    -- Sum of Squares Between groups
    SELECT
        SUM(n_j * POWER(mean_j - (SELECT grand_mean FROM overall_stats), 2)) AS SSB
    FROM group_stats
), 
ssw AS (
    -- Sum of Squares Within groups
    SELECT
        SUM(POWER(c.log_expr - g.mean_j, 2)) AS SSW
    FROM combined c
    JOIN group_stats g
      ON c.mutation_type = g.mutation_type
), 
anova AS (
    SELECT
        o.N                                AS total_samples,
        o.k                                AS mutation_types,
        s_between.SSB / (o.k - 1)          AS MS_between,
        s_within.SSW / (o.N - o.k)         AS MS_within
    FROM overall_stats o
    CROSS JOIN ssb s_between
    CROSS JOIN ssw s_within
)
SELECT
    total_samples,
    mutation_types,
    ROUND(MS_between, 4)                      AS mean_square_between_groups,
    ROUND(MS_within, 4)                       AS mean_square_within_groups,
    ROUND(MS_between / MS_within, 4)          AS f_statistic
FROM anova;