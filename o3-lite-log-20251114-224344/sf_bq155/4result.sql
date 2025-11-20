WITH cases_filtered AS (
    /* 1.  TCGA-BRCA cases: age ≤ 80 & stage in I / II / IIA */
    SELECT DISTINCT
        "case_barcode"
    FROM TCGA_HG38_DATA_V0.TCGA_BIOCLIN_V0.CLINICAL
    WHERE "project_short_name" = 'TCGA-BRCA'
      AND "age_at_diagnosis" <= 80
      AND "pathologic_stage" IN ('Stage I','Stage II','Stage IIA')
),
rna AS (
    /* 2.  Log10-transformed mean RNA-Seq counts for SNORA31 per sample */
    SELECT
        r."sample_barcode",
        LOG(10, AVG(r."HTSeq__Counts" + 1))  AS "snora31_log10"
    FROM TCGA_HG38_DATA_V0.TCGA_HG38_DATA_V0.RNASEQ_GENE_EXPRESSION r
    JOIN cases_filtered c
      ON r."case_barcode" = c."case_barcode"
    WHERE r."gene_name" = 'SNORA31'
    GROUP BY r."sample_barcode"
),
mirna AS (
    /* 3.  Average miRNA expression per sample & miRNA */
    SELECT
        m."sample_barcode",
        m."mirna_id",
        AVG(m."reads_per_million_miRNA_mapped") AS "mirna_expr"
    FROM TCGA_HG38_DATA_V0.TCGA_HG38_DATA_V0.MIRNASEQ_EXPRESSION m
    JOIN cases_filtered c
      ON m."case_barcode" = c."case_barcode"
    GROUP BY m."sample_barcode", m."mirna_id"
),
joined AS (
    /* 4.  Join SNORA31 and miRNA expressions */
    SELECT
        mi."mirna_id",
        rn."snora31_log10",
        mi."mirna_expr"
    FROM rna  rn
    JOIN mirna mi
      ON rn."sample_barcode" = mi."sample_barcode"
),
stats AS (
    /* 5.  Pearson correlation per miRNA */
    SELECT
        "mirna_id",
        COUNT(*)                             AS "n_samples",
        CORR("snora31_log10","mirna_expr")   AS "pearson_r"
    FROM joined
    GROUP BY "mirna_id"
    HAVING COUNT(*) > 25
       AND ABS(CORR("snora31_log10","mirna_expr")) BETWEEN 0.3 AND 1.0
)
SELECT
    "mirna_id",
    "n_samples",
    "pearson_r",
    /* 6.  t-statistic:  r * sqrt((n-2)/(1-r²)) */
    "pearson_r" * SQRT( ("n_samples" - 2) / (1 - POWER("pearson_r", 2)) ) AS "t_statistic"
FROM stats
ORDER BY ABS("t_statistic") DESC;