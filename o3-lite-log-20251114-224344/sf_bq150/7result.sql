WITH expression AS (  -- TP53 expression (log10) for TCGA-BRCA
    SELECT
        "sample_barcode"                                      AS sample_barcode,
        LOG(10, "normalized_count")                           AS log_expr          -- log10 transform
    FROM TCGA_HG19_DATA_V0.TCGA_HG19_DATA_V0.RNASEQ_GENE_EXPRESSION_UNC_RSEM
    WHERE "project_short_name" = 'TCGA-BRCA'
      AND "HGNC_gene_symbol"  = 'TP53'
      AND "normalized_count"  > 0
), mutations AS (      -- TP53 mutation classifications in BRCA tumor samples
    SELECT
        "sample_barcode_tumor"                                AS sample_barcode,
        "Variant_Classification"                              AS mutation_type
    FROM TCGA_HG19_DATA_V0.TCGA_HG19_DATA_V0.SOMATIC_MUTATION_MC3
    WHERE "project_short_name" = 'TCGA-BRCA'
      AND "Hugo_Symbol" = 'TP53'
), mut_per_sample AS ( -- one (first alphabetically) mutation type per sample
    SELECT
        sample_barcode,
        MIN(mutation_type)                                    AS mutation_type
    FROM mutations
    GROUP BY sample_barcode
), merged AS (         -- merge expression with mutation data, label wild type
    SELECT
        e.sample_barcode,
        e.log_expr,
        COALESCE(m.mutation_type, 'Wild_Type')                AS mutation_type
    FROM expression e
    LEFT JOIN mut_per_sample m
      ON e.sample_barcode = m.sample_barcode
), overall AS (        -- total sample count, groups, grand mean
    SELECT
        COUNT(*)                                             AS N,
        COUNT(DISTINCT mutation_type)                        AS k,
        AVG(log_expr)                                        AS grand_mean
    FROM merged
), group_stats AS (    -- per-group stats
    SELECT
        mutation_type,
        COUNT(*)                                             AS n_j,
        AVG(log_expr)                                        AS mean_j
    FROM merged
    GROUP BY mutation_type
), ss_between AS (     -- sum of squares between groups
    SELECT
        SUM(g.n_j * POWER(g.mean_j - o.grand_mean, 2))       AS ssb
    FROM group_stats g
    CROSS JOIN overall o
), ss_within AS (      -- sum of squares within groups
    SELECT
        SUM(POWER(m.log_expr - g.mean_j, 2))                 AS ssw
    FROM merged m
    JOIN group_stats g
      ON m.mutation_type = g.mutation_type
)
SELECT
    o.N                                                     AS total_samples,
    o.k                                                     AS num_mutation_types,
    ROUND(ssb.ssb / (o.k - 1), 4)                           AS mean_square_between,
    ROUND(ssw.ssw / (o.N - o.k), 4)                         AS mean_square_within,
    ROUND( (ssb.ssb / (o.k - 1)) / (ssw.ssw / (o.N - o.k)), 4) AS f_statistic
FROM overall o
CROSS JOIN ss_between ssb
CROSS JOIN ss_within ssw;