SELECT
  "gene_name",
  VAR_POP("fpkm_uq_unstranded") AS "expression_variance"
FROM
  TCGA.TCGA_VERSIONED."RNASEQ_HG38_GDC_R40"
WHERE
  "project_short_name" = 'TCGA-BRCA'               -- focus on the BRCA project
  AND "sample_type_name" = 'Solid Tissue Normal'   -- only Solid Tissue Normal samples
  AND "gene_type" = 'protein_coding'               -- restrict to protein-coding genes
  AND "fpkm_uq_unstranded" IS NOT NULL             -- exclude missing expression values
  AND "gene_name" IS NOT NULL                      -- ensure gene name is present
GROUP BY
  "gene_name"
ORDER BY
  "expression_variance" DESC                       -- highest variance first
LIMIT 5;                                           -- top five genes