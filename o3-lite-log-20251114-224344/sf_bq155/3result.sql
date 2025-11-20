WITH brca_cases AS (
    /* 1.  TCGA-BRCA patients meeting clinical criteria */
    SELECT DISTINCT "case_barcode"
    FROM TCGA_HG38_DATA_V0.TCGA_BIOCLIN_V0.CLINICAL
    WHERE "project_short_name" = 'TCGA-BRCA'
      AND "age_at_diagnosis"   <= 80
      AND "pathologic_stage" IN ('Stage I', 'Stage II', 'Stage IIA')
),
snora31_exp AS (
    /* 2.  Log10-transformed mean RNA-Seq expression of SNORA31 per sample */
    SELECT
        "sample_barcode",
        LOG(10, AVG("HTSeq__Counts") + 1) AS "snora31_log_expr"
    FROM TCGA_HG38_DATA_V0.TCGA_HG38_DATA_V0.RNASEQ_GENE_EXPRESSION
    WHERE "project_short_name" = 'TCGA-BRCA'
      AND "gene_name"          = 'SNORA31'
      AND "case_barcode" IN (SELECT "case_barcode" FROM brca_cases)
    GROUP BY "sample_barcode"
),
mirna_exp AS (
    /* 3.  Mean miRNA-Seq expression per microRNA per sample */
    SELECT
        "sample_barcode",
        "mirna_id",
        AVG("reads_per_million_miRNA_mapped") AS "mirna_expr"
    FROM TCGA_HG38_DATA_V0.TCGA_HG38_DATA_V0.MIRNASEQ_EXPRESSION
    WHERE "project_short_name" = 'TCGA-BRCA'
      AND "case_barcode" IN (SELECT "case_barcode" FROM brca_cases)
    GROUP BY
        "sample_barcode",
        "mirna_id"
),
joined_expr AS (
    /* 4.  Pair SNORA31 expression with each miRNA expression for common samples */
    SELECT
        m."mirna_id",
        s."snora31_log_expr" AS gene_expr,
        m."mirna_expr"       AS mirna_expr
    FROM snora31_exp s
    JOIN mirna_exp  m
      ON s."sample_barcode" = m."sample_barcode"
),
corr_stats AS (
    /* 5.  Pearson correlation and sample size per miRNA */
    SELECT
        "mirna_id",
        COUNT(*)                    AS n_samples,
        CORR(gene_expr, mirna_expr) AS r
    FROM joined_expr
    GROUP BY "mirna_id"
)
SELECT
    "mirna_id",
    n_samples,
    r                                   AS pearson_r,
    (r * SQRT(n_samples - 2) / SQRT(1 - r * r)) AS t_statistic
FROM corr_stats
WHERE n_samples > 25
  AND ABS(r) BETWEEN 0.3 AND 0.999999   -- avoid division by zero at |r| = 1
ORDER BY t_statistic DESC;