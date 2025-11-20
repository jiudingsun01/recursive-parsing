WITH clinical_filtered AS (
    /* TCGA-BRCA cases: age ≤ 80 y (or 80 y in days) and early pathologic stage */
    SELECT DISTINCT
           "case_barcode"
    FROM   "TCGA_HG38_DATA_V0"."TCGA_BIOCLIN_V0"."CLINICAL"
    WHERE  "project_short_name" = 'TCGA-BRCA'
      AND  "age_at_diagnosis" IS NOT NULL
      AND  (
              ("age_at_diagnosis" <= 80)          -- already in years
           OR ("age_at_diagnosis" <= 80 * 365)    -- stored in days
           )
      AND  "pathologic_stage" IN ('Stage I','Stage II','Stage IIA')
),
rna AS (
    /* log10-transformed mean SNORA31 counts per case */
    SELECT 
           "case_barcode",
           AVG( LOG(10, "HTSeq__Counts" + 1) ) AS "expr_snora31"
    FROM   "TCGA_HG38_DATA_V0"."TCGA_HG38_DATA_V0"."RNASEQ_GENE_EXPRESSION"
    WHERE  "project_short_name" = 'TCGA-BRCA'
      AND  "gene_name" = 'SNORA31'
    GROUP BY "case_barcode"
),
mirna AS (
    /* mean miRNA expression (all miRNAs) per case */
    SELECT 
           "case_barcode",
           AVG( "reads_per_million_miRNA_mapped" ) AS "avg_mirna_expr"
    FROM   "TCGA_HG38_DATA_V0"."TCGA_HG38_DATA_V0"."MIRNASEQ_EXPRESSION"
    WHERE  "project_short_name" = 'TCGA-BRCA'
    GROUP BY "case_barcode"
),
combined AS (
    /* intersect eligible cases with both expression profiles */
    SELECT 
           cf."case_barcode",
           r."expr_snora31",
           m."avg_mirna_expr"
    FROM   clinical_filtered cf
    JOIN   rna  r ON r."case_barcode"  = cf."case_barcode"
    JOIN   mirna m ON m."case_barcode" = cf."case_barcode"
    WHERE  r."expr_snora31"  IS NOT NULL
      AND  m."avg_mirna_expr" IS NOT NULL
),
stats AS (
    /* compute sample size (n) and Pearson correlation */
    SELECT 
           COUNT(*)                               AS n_samples,
           CORR("expr_snora31", "avg_mirna_expr") AS pearson_r
    FROM   combined
)
SELECT 
       n_samples,
       ROUND(pearson_r, 4)                                                            AS pearson_r,
       /* t-statistic only if criteria met; else NULL */
       CASE 
            WHEN n_samples > 25 
             AND ABS(pearson_r) BETWEEN 0.3 AND 1.0
            THEN ROUND( pearson_r * SQRT(n_samples - 2) / SQRT(1 - POWER(pearson_r, 2)) , 4)
            ELSE NULL
       END                                                                            AS t_statistic
FROM   stats;