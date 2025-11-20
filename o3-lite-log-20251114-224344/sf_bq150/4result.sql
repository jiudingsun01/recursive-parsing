WITH expr AS (  -- TP53 expression (log10 transformed) in TCGA-BRCA primary-tumor samples
    SELECT
        "sample_barcode",
        LOG(10, "normalized_count")         AS log_expr
    FROM TCGA_HG19_DATA_V0.TCGA_HG19_DATA_V0."RNASEQ_GENE_EXPRESSION_UNC_RSEM"
    WHERE "project_short_name" = 'TCGA-BRCA'
      AND "HGNC_gene_symbol"   = 'TP53'
      AND "normalized_count"  > 0
      AND "sample_barcode" LIKE '%-01A%'    -- primary-tumor samples
),
muts AS (        -- mutation type for TP53 in the same cohort
    SELECT
        "sample_barcode_tumor"              AS sample_barcode,
        MIN("Variant_Classification")       AS mutation_type   -- one label per sample
    FROM TCGA_HG19_DATA_V0.TCGA_HG19_DATA_V0."SOMATIC_MUTATION_MC3"
    WHERE "project_short_name" = 'TCGA-BRCA'
      AND "Hugo_Symbol"        = 'TP53'
    GROUP BY "sample_barcode_tumor"
),
expr_mut AS (    -- merge expression with mutation info; assign Wild_Type if no mutation
    SELECT
        e."sample_barcode",
        e.log_expr,
        COALESCE(m.mutation_type, 'Wild_Type') AS mutation_type
    FROM expr e
    LEFT JOIN muts m
      ON e."sample_barcode" = m.sample_barcode
),
stats AS (       -- overall counts and grand mean
    SELECT
        COUNT(*)                      AS N_total,
        COUNT(DISTINCT mutation_type) AS k_groups,
        AVG(log_expr)                 AS grand_mean
    FROM expr_mut
),
group_stats AS ( -- per mutation-type counts and means
    SELECT
        mutation_type,
        COUNT(*)      AS n_j,
        AVG(log_expr) AS mean_j
    FROM expr_mut
    GROUP BY mutation_type
),
ssb AS (         -- sum of squares between groups
    SELECT
        SUM(gs.n_j * POWER(gs.mean_j - st.grand_mean, 2)) AS SSB
    FROM group_stats gs
    CROSS JOIN stats st
),
ssw AS (         -- sum of squares within groups
    SELECT
        SUM(POWER(em.log_expr - gs.mean_j, 2)) AS SSW
    FROM expr_mut em
    JOIN group_stats gs
      ON em.mutation_type = gs.mutation_type
)
SELECT
    st.N_total                                                    AS total_samples,
    st.k_groups                                                   AS mutation_types,
    ROUND(ssb.SSB / (st.k_groups - 1), 4)                         AS mean_square_between,
    ROUND(ssw.SSW / (st.N_total - st.k_groups), 4)                AS mean_square_within,
    ROUND( (ssb.SSB / (st.k_groups - 1)) /
           (ssw.SSW / (st.N_total - st.k_groups)), 4)             AS F_statistic
FROM stats st
CROSS JOIN ssb
CROSS JOIN ssw;