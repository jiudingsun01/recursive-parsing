WITH brca_rnaseq AS (
    -- keep only BRCA protein-coding rows and unique (case, sample_type) pairs
    SELECT DISTINCT 
           "case_barcode",
           "sample_type_name"
    FROM TCGA.TCGA_VERSIONED."RNASEQ_HG38_GDC_R35"
    WHERE "project_short_name" = 'TCGA-BRCA'
      AND "gene_type" = 'protein_coding'
)

SELECT
    "case_barcode",
    LISTAGG(DISTINCT "sample_type_name", ', ') AS "sample_types_present",
    COUNT(DISTINCT "sample_type_name")        AS "num_sample_types"
FROM brca_rnaseq
GROUP BY "case_barcode"
HAVING COUNT(DISTINCT "sample_type_name") > 1                              -- multiple tissue types
   AND SUM(CASE WHEN "sample_type_name" = 'Solid Tissue Normal' THEN 1 ELSE 0 END) > 0  -- includes STN
ORDER BY "case_barcode";