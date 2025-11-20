SELECT
    "case_barcode"                                         AS "tcga_case_barcode",
    LISTAGG(DISTINCT "sample_type_name", ', ') 
        WITHIN GROUP (ORDER BY "sample_type_name")         AS "sample_types_present",
    COUNT(DISTINCT "sample_type_name")                     AS "num_sample_types"
FROM (
    /*  keep only BRCA protein-coding RNA-seq rows and remove duplicate
        (case_barcode , sample_type_name) combinations      */
    SELECT DISTINCT 
           "case_barcode",
           "sample_type_name"
    FROM   "TCGA"."TCGA_VERSIONED"."RNASEQ_HG38_GDC_R35"
    WHERE  "project_short_name" = 'TCGA-BRCA'
      AND  "gene_type"         = 'protein_coding'
)
GROUP BY
    "case_barcode"
HAVING
    /*   at least two different tissue/sample types         */
    COUNT(DISTINCT "sample_type_name") > 1
    /*   and one of them must be Solid Tissue Normal        */
    AND MAX(CASE WHEN "sample_type_name" = 'Solid Tissue Normal' THEN 1 ELSE 0 END) = 1
ORDER BY
    "num_sample_types" DESC,
    "tcga_case_barcode";