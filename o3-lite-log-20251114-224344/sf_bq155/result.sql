WITH clinical_brca AS (   -- TCGA-BRCA patients meeting clinical criteria
    SELECT DISTINCT "case_barcode"
    FROM TCGA_HG38_DATA_V0.TCGA_BIOCLIN_V0.CLINICAL
    WHERE "project_short_name" = 'TCGA-BRCA'
      AND "age_at_diagnosis" <= 80
      AND "pathologic_stage" IN ('Stage I','Stage II','Stage IIA')
),
gene_expr AS (           -- log10-transformed average RNA-Seq counts (+1) for SNORA31
    SELECT
        r."sample_barcode",
        LOG(10, AVG(r."HTSeq__Counts") + 1) AS "gene_expr"
    FROM TCGA_HG38_DATA_V0.TCGA_HG38_DATA_V0.RNASEQ_GENE_EXPRESSION r
    JOIN clinical_brca cb
      ON r."case_barcode" = cb."case_barcode"
    WHERE r."gene_name" = 'SNORA31'
    GROUP BY r."sample_barcode"
),
mirna_expr AS (          -- average miRNA expression per sample per miRNA
    SELECT
        m."sample_barcode",
        m."mirna_id",
        AVG(m."reads_per_million_miRNA_mapped") AS "mirna_expr"
    FROM TCGA_HG38_DATA_V0.TCGA_HG38_DATA_V0.MIRNASEQ_EXPRESSION m
    JOIN clinical_brca cb
      ON m."case_barcode" = cb."case_barcode"
    GROUP BY m."sample_barcode", m."mirna_id"
),
paired_data AS (         -- merge gene & miRNA expression by sample
    SELECT
        me."mirna_id",
        ge."gene_expr",
        me."mirna_expr"
    FROM mirna_expr me
    JOIN gene_expr ge
      ON me."sample_barcode" = ge."sample_barcode"
),
correlations AS (        -- Pearson correlations per miRNA
    SELECT
        "mirna_id",
        COUNT(*)                        AS "n_samples",
        CORR("gene_expr","mirna_expr")  AS "r"
    FROM paired_data
    GROUP BY "mirna_id"
),
filtered AS (            -- retain required miRNAs and compute t-statistic
    SELECT
        "mirna_id",
        "n_samples",
        "r",
        ("r" * SQRT("n_samples" - 2) / SQRT(1 - "r" * "r")) AS "t_stat"
    FROM correlations
    WHERE "n_samples" > 25
      AND ABS("r") BETWEEN 0.3 AND 1.0
)
SELECT *
FROM filtered
ORDER BY ABS("t_stat") DESC;