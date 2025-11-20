WITH eligible_cases AS (   -- TCGA-BRCA cases ≤ 80 yrs & early pathologic stage
    SELECT DISTINCT "case_barcode"
    FROM TCGA_HG38_DATA_V0.TCGA_BIOCLIN_V0."CLINICAL"
    WHERE "project_short_name" = 'TCGA-BRCA'
      AND "age_at_diagnosis" <= 80
      AND "pathologic_stage" IN ('Stage I','Stage II','Stage IIA')
),
snora_expr AS (            -- log10(AVG(HTSeq__Counts)+1) for SNORA31 per sample
    SELECT
        "sample_barcode",
        LOG(10, AVG(COALESCE("HTSeq__Counts",0)) + 1) AS log_snora_expr
    FROM TCGA_HG38_DATA_V0.TCGA_HG38_DATA_V0."RNASEQ_GENE_EXPRESSION"
    WHERE "project_short_name" = 'TCGA-BRCA'
      AND "gene_name" = 'SNORA31'
    GROUP BY "sample_barcode"
),
mirna_expr AS (            -- average miRNA expression per sample-miRNA
    SELECT
        "sample_barcode",
        "mirna_id",
        AVG(COALESCE("reads_per_million_miRNA_mapped",0)) AS mirna_expr
    FROM TCGA_HG38_DATA_V0.TCGA_HG38_DATA_V0."MIRNASEQ_EXPRESSION"
    WHERE "project_short_name" = 'TCGA-BRCA'
    GROUP BY "sample_barcode", "mirna_id"
),
combined AS (              -- join RNA & miRNA expressions, keep eligible cases
    SELECT
        me."mirna_id",
        se.log_snora_expr,
        me.mirna_expr
    FROM snora_expr se
    JOIN mirna_expr me
          ON me."sample_barcode" = se."sample_barcode"
    JOIN eligible_cases ec
          ON ec."case_barcode" = SUBSTR(se."sample_barcode",1,12)
),
stats AS (                 -- compute Pearson r and sample count
    SELECT
        "mirna_id",
        COUNT(*)                           AS n,
        CORR(log_snora_expr, mirna_expr)   AS r
    FROM combined
    GROUP BY "mirna_id"
)
SELECT
    "mirna_id",
    n                                   AS "num_samples",
    r                                   AS "pearson_r",
    r * SQRT(n - 2) / SQRT(1 - r * r)   AS "t_statistic"
FROM stats
WHERE n > 25
  AND ABS(r) BETWEEN 0.3 AND 1.0
ORDER BY ABS("t_statistic") DESC;