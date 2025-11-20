/* ---------------------------------------------------------------------------------
   RNA-seq expression (hg19, Release 2017-02) of MDM2, TP53, CDKN1A, and CCNE1
   in TCGA-BLCA cases that carry a CDKN2A mutation (MC3 2017-02), together with
   selected clinical features from GDC Clinical Release 39.
-----------------------------------------------------------------------------------*/

WITH cdkn2a_mut_cases AS (             -- 1. BLCA cases with CDKN2A mutations
    SELECT DISTINCT
           "case_barcode"
    FROM   TCGA.TCGA_VERSIONED."SOMATIC_MUTATION_HG19_MC3_2017_02"
    WHERE  "project_short_name" = 'TCGA-BLCA'
      AND  "Hugo_Symbol"        = 'CDKN2A'
),

expr_raw AS (                          -- 2. RNA-seq expression for genes of interest
    SELECT
           r."case_barcode",
           r."HGNC_gene_symbol"  AS "gene",
           r."normalized_count"  AS "expr_value"
    FROM   TCGA.TCGA_VERSIONED."RNASEQ_HG19_GDC_2017_02" r
           JOIN cdkn2a_mut_cases m
             ON r."case_barcode" = m."case_barcode"
    WHERE  r."project_short_name" = 'TCGA-BLCA'
      AND  r."HGNC_gene_symbol" IN ('MDM2','TP53','CDKN1A','CCNE1')
      AND  r."normalized_count" IS NOT NULL
),

expr_pivot AS (                        -- 3. Pivot to one row per case
    SELECT
           "case_barcode",
           AVG(CASE WHEN "gene" = 'MDM2'   THEN "expr_value" END) AS "MDM2_Expr",
           AVG(CASE WHEN "gene" = 'TP53'   THEN "expr_value" END) AS "TP53_Expr",
           AVG(CASE WHEN "gene" = 'CDKN1A' THEN "expr_value" END) AS "CDKN1A_Expr",
           AVG(CASE WHEN "gene" = 'CCNE1'  THEN "expr_value" END) AS "CCNE1_Expr"
    FROM   expr_raw
    GROUP  BY "case_barcode"
)

-- 4. Merge with clinical information
SELECT
       p."case_barcode"                                 AS "Case_Barcode",
       c."demo__gender"                                 AS "Gender",
       c."demo__race"                                   AS "Race",
       c."demo__ethnicity"                              AS "Ethnicity",
       c."demo__vital_status"                           AS "Vital_Status",
       c."diag__year_of_diagnosis"                      AS "Year_of_Diagnosis",
       c."diag__ajcc_pathologic_stage"                  AS "AJCC_Pathologic_Stage",
       c."diag__ajcc_clinical_stage"                    AS "AJCC_Clinical_Stage",
       ROUND(p."MDM2_Expr",   4) AS "MDM2_Normalized",
       ROUND(p."TP53_Expr",   4) AS "TP53_Normalized",
       ROUND(p."CDKN1A_Expr", 4) AS "CDKN1A_Normalized",
       ROUND(p."CCNE1_Expr",  4) AS "CCNE1_Normalized"
FROM       expr_pivot                                  p
LEFT JOIN  TCGA.TCGA_VERSIONED."CLINICAL_GDC_R39"      c
       ON  p."case_barcode" = c."submitter_id"
ORDER BY    p."case_barcode";