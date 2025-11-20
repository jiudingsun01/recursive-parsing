WITH brca_stn AS (
    SELECT
        "gene_name",
        "fpkm_uq_unstranded"    AS "expr_value"
    FROM
        TCGA.TCGA_VERSIONED.RNASEQ_HG38_GDC_R40
    WHERE
        "project_short_name"  = 'TCGA-BRCA'                 -- limit to TCGA-BRCA project
        AND "sample_type_name" = 'Solid Tissue Normal'      -- only Solid Tissue Normal samples
        AND "gene_type"        = 'protein_coding'           -- only protein-coding genes
        AND "fpkm_uq_unstranded" IS NOT NULL                -- ensure numeric values
        AND "gene_name" IS NOT NULL                         -- keep valid gene names
)

SELECT
    "gene_name",
    VAR_SAMP("expr_value") AS "expression_variance"         -- sample variance of expression
FROM
    brca_stn
GROUP BY
    "gene_name"
ORDER BY
    "expression_variance" DESC
LIMIT 5;