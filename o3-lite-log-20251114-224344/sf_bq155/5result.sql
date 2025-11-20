WITH eligible_cases AS (
    SELECT DISTINCT "case_barcode"
    FROM TCGA_HG38_DATA_V0.TCGA_BIOCLIN_V0.CLINICAL
    WHERE "project_short_name" = 'TCGA-BRCA'
      AND "age_at_diagnosis" IS NOT NULL
      AND "age_at_diagnosis" <= 80 * 365
      AND (
            "pathologic_stage" IN ('Stage I', 'Stage II', 'Stage IIA')
         OR  "pathologic_stage" LIKE 'Stage I%'   -- includes Stage IA, IB, IS
         )
),
snora AS (
    SELECT
        "sample_barcode",
        LOG(10, CAST("HTSeq__Counts" + 1 AS FLOAT)) AS "snora_log"
    FROM TCGA_HG38_DATA_V0.TCGA_HG38_DATA_V0.RNASEQ_GENE_EXPRESSION
    WHERE "project_short_name" = 'TCGA-BRCA'
      AND "gene_name" = 'SNORA31'
      AND "case_barcode" IN (SELECT "case_barcode" FROM eligible_cases)
),
mirna AS (
    SELECT
        "sample_barcode",
        "mirna_id",
        "reads_per_million_miRNA_mapped" AS "mirna_expr"
    FROM TCGA_HG38_DATA_V0.TCGA_HG38_DATA_V0.MIRNASEQ_EXPRESSION
    WHERE "project_short_name" = 'TCGA-BRCA'
      AND "case_barcode" IN (SELECT "case_barcode" FROM eligible_cases)
),
joined AS (
    SELECT
        m."mirna_id",
        s."snora_log",
        m."mirna_expr"
    FROM mirna m
    JOIN snora s
      ON m."sample_barcode" = s."sample_barcode"
),
corr_stats AS (
    SELECT
        "mirna_id",
        COUNT(*)::INTEGER AS n,
        CORR("snora_log", "mirna_expr") AS r
    FROM joined
    GROUP BY "mirna_id"
    HAVING COUNT(*) > 25
       AND ABS(CORR("snora_log", "mirna_expr")) BETWEEN 0.3 AND 1.0
)
SELECT
    "mirna_id",
    n,
    r,
    ROUND( r * SQRT(n - 2) / SQRT(1 - r * r), 4 ) AS "t_statistic"
FROM corr_stats
ORDER BY ABS("t_statistic") DESC;