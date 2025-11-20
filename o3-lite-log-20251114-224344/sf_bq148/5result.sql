WITH brca_stn AS (
    SELECT
        "gene_name",
        "fpkm_uq_unstranded"
    FROM TCGA.TCGA_VERSIONED."RNASEQ_HG38_GDC_R40"
    WHERE
        "project_short_name" = 'TCGA-BRCA'
        AND "sample_type_name" = 'Solid Tissue Normal'
        AND "gene_type" = 'protein_coding'
        AND "fpkm_uq_unstranded" IS NOT NULL
)
SELECT
    "gene_name",
    ROUND(VAR_SAMP("fpkm_uq_unstranded"), 4) AS "expression_variance"
FROM brca_stn
GROUP BY "gene_name"
ORDER BY "expression_variance" DESC
LIMIT 5;