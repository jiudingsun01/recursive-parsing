WITH brca_solid_normal AS (
    SELECT
        "gene_name",
        "fpkm_uq_unstranded"
    FROM TCGA.TCGA_VERSIONED.RNASEQ_HG38_GDC_R35
    WHERE "project_short_name" = 'TCGA-BRCA'
      AND "sample_type_name" = 'Solid Tissue Normal'
      AND "gene_type" = 'protein_coding'
      AND "fpkm_uq_unstranded" IS NOT NULL
)

SELECT
    "gene_name",
    ROUND(VAR_SAMP("fpkm_uq_unstranded"), 4) AS "expression_variance"
FROM brca_solid_normal
GROUP BY "gene_name"
HAVING COUNT(*) > 1          -- ensure variance is calculable (at least two samples)
ORDER BY "expression_variance" DESC
LIMIT 5;