WITH patient_filter AS (   -- 1)  TCGA-BRCA cases meeting the clinical criteria
    SELECT DISTINCT c."case_barcode"
    FROM TCGA_HG38_DATA_V0.TCGA_BIOCLIN_V0.CLINICAL c
    WHERE c."project_short_name" = 'TCGA-BRCA'
      AND c."age_at_diagnosis" IS NOT NULL
      AND c."age_at_diagnosis" <= 80                 -- ≤ 80 years
      AND c."pathologic_stage" IN ('Stage I','Stage II','Stage IIA')
),
snora_counts AS (          -- 2)  RNA-Seq counts for SNORA31 per case
    SELECT 
        r."case_barcode",
        AVG(r."HTSeq__Counts") AS "avg_counts"       -- average across replicates
    FROM TCGA_HG38_DATA_V0.TCGA_HG38_DATA_V0.RNASEQ_GENE_EXPRESSION r
    WHERE r."project_short_name" = 'TCGA-BRCA'
      AND r."gene_name" = 'SNORA31'
    GROUP BY r."case_barcode"
),
snora_expr AS (            -- 3)  log10-transformed SNORA31 expression
    SELECT 
        pf."case_barcode",
        LOG(10, sc."avg_counts" + 1) AS "snora_log10_expr"
    FROM patient_filter pf
    JOIN snora_counts sc
      ON pf."case_barcode" = sc."case_barcode"
),
mirna_expr AS (            -- 4)  average miRNA expression per case & miRNA
    SELECT
        pf."case_barcode",
        me."mirna_id",
        AVG(me."reads_per_million_miRNA_mapped") AS "avg_mirna_expr"
    FROM patient_filter pf
    JOIN TCGA_HG38_DATA_V0.TCGA_HG38_DATA_V0.MIRNASEQ_EXPRESSION me
      ON pf."case_barcode" = me."case_barcode"
    WHERE me."project_short_name" = 'TCGA-BRCA'
    GROUP BY pf."case_barcode", me."mirna_id"
),
joined AS (                -- 5)  cases having both SNORA31 and miRNA data
    SELECT 
        m."mirna_id",
        s."snora_log10_expr",
        m."avg_mirna_expr"
    FROM snora_expr s
    JOIN mirna_expr m
      ON s."case_barcode" = m."case_barcode"
),
stats AS (                 -- 6)  correlation, sample size and filters
    SELECT
        "mirna_id",
        COUNT(*)                                   AS "n_samples",
        CORR("snora_log10_expr","avg_mirna_expr")  AS "pearson_r"
    FROM joined
    GROUP BY "mirna_id"
    HAVING COUNT(*) > 25
       AND ABS(CORR("snora_log10_expr","avg_mirna_expr")) BETWEEN 0.3 AND 1.0
)
SELECT
    "mirna_id",
    "n_samples",
    ROUND("pearson_r", 4)                                                      AS "pearson_r",
    ROUND( ("pearson_r"*SQRT("n_samples"-2) / SQRT(1-POWER("pearson_r",2)) ), 4) AS "t_statistic"
FROM stats
ORDER BY ABS("pearson_r") DESC;