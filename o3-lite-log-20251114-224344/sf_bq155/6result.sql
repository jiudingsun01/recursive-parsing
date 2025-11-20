WITH clinical_filtered AS (
    /* 1.  BRCA cases with required age and pathological stage */
    SELECT DISTINCT 
           "case_barcode"
    FROM   TCGA_HG38_DATA_V0.TCGA_BIOCLIN_V0.CLINICAL
    WHERE  "project_short_name" = 'TCGA-BRCA'
      AND  "age_at_diagnosis" IS NOT NULL
      AND  "age_at_diagnosis" <= 80
      AND  "pathologic_stage" IN ('Stage I','Stage II','Stage IIA')
), 
snora_expr AS (
    /* 2.  Log10-transformed mean RNA-Seq counts for SNORA31 */
    SELECT  
           re."sample_barcode",
           LOG(10, AVG(re."HTSeq__Counts" + 1)) AS "snora_expr"
    FROM     TCGA_HG38_DATA_V0.TCGA_HG38_DATA_V0.RNASEQ_GENE_EXPRESSION   re
    JOIN     clinical_filtered                                            cf
          ON re."case_barcode" = cf."case_barcode"
    WHERE    re."project_short_name" = 'TCGA-BRCA'
      AND    re."gene_name" = 'SNORA31'
    GROUP BY re."sample_barcode"
), 
mirna_expr AS (
    /* 3.  Mean miRNA-Seq expression per miRNA per sample */
    SELECT  
           me."sample_barcode",
           me."mirna_id",
           AVG(me."reads_per_million_miRNA_mapped") AS "mirna_expr"
    FROM     TCGA_HG38_DATA_V0.TCGA_HG38_DATA_V0.MIRNASEQ_EXPRESSION      me
    JOIN     clinical_filtered                                            cf
          ON me."case_barcode" = cf."case_barcode"
    WHERE    me."project_short_name" = 'TCGA-BRCA'
    GROUP BY me."sample_barcode",
             me."mirna_id"
), 
joined_data AS (
    /* 4.  Samples with both SNORA31 and miRNA expression */
    SELECT  
           m."mirna_id",
           s."snora_expr",
           m."mirna_expr"
    FROM     snora_expr  s
    JOIN     mirna_expr  m
          ON s."sample_barcode" = m."sample_barcode"
), 
corr_stats AS (
    /* 5.  Pearson correlation r and sample count n for each miRNA */
    SELECT  
           "mirna_id",
           COUNT(*)                                   AS "n_samples",
           CORR("snora_expr","mirna_expr")            AS "r"
    FROM     joined_data
    GROUP BY "mirna_id"
)
SELECT  
       "mirna_id",
       "n_samples",
       "r"                                                       AS "pearson_r",
       /* t = r * sqrt(n-2) / sqrt(1 - r^2) */
       "r" * SQRT("n_samples" - 2) / SQRT(1 - POWER("r",2))      AS "t_statistic"
FROM     corr_stats
WHERE    "n_samples" > 25
  AND    ABS("r") BETWEEN 0.3 AND 1.0
ORDER BY ABS("t_statistic") DESC;