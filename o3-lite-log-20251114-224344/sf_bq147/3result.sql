SELECT
    "case_barcode"                                 AS "tcga_case_barcode",
    LISTAGG(DISTINCT "sample_type_name", ', ') 
        WITHIN GROUP (ORDER BY "sample_type_name") AS "sample_types_present",
    COUNT(DISTINCT "sample_barcode")               AS "total_rnaseq_samples"
FROM
    TCGA.TCGA_VERSIONED.RNASEQ_HG38_GDC_R35
WHERE
    "project_short_name" = 'TCGA-BRCA'          -- breast-cancer project
    AND "gene_type"        = 'protein_coding'   -- only protein-coding genes
GROUP BY
    "case_barcode"
HAVING
       COUNT(DISTINCT "sample_type_name") > 1               -- multiple tissue types
   AND SUM(CASE WHEN "sample_type_name" = 'Solid Tissue Normal' THEN 1 ELSE 0 END) > 0  -- includes STN
ORDER BY
    "tcga_case_barcode";