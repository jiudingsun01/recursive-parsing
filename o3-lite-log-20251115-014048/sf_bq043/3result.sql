/*  RNA-Seq FPKM expression (hg38, Release R35) for MDM2, TP53, CDKN1A, CCNE1
    together with key clinical attributes (GDC Clinical Release 39)
    in TCGA-BLCA patients whose tumors carry CDKN2A somatic mutations
    (MC3, hg19, Feb-2017 release).                                             */

WITH mutated_cases AS (   -- CDKN2A-mutant BLCA cases
    SELECT DISTINCT "case_barcode"
    FROM TCGA.TCGA_VERSIONED."SOMATIC_MUTATION_HG19_MC3_2017_02"
    WHERE "project_short_name" = 'TCGA-BLCA'
      AND "Hugo_Symbol"        = 'CDKN2A'
),

expr_raw AS (            -- RNA-Seq expression for the four genes
    SELECT
        r."case_barcode",
        r."gene_name",
        r."fpkm_unstranded" AS "FPKM"
    FROM TCGA.TCGA_VERSIONED."RNASEQ_HG38_GDC_R35" r
    WHERE r."project_short_name" = 'TCGA-BLCA'
      AND r."gene_name" IN ('MDM2', 'TP53', 'CDKN1A', 'CCNE1')
      AND r."case_barcode" IN (SELECT "case_barcode" FROM mutated_cases)
),

expr_pivot AS (          -- pivot gene expression into columns
    SELECT
        "case_barcode",
        MAX(CASE WHEN "gene_name" = 'MDM2'   THEN "FPKM" END) AS "MDM2_FPKM",
        MAX(CASE WHEN "gene_name" = 'TP53'   THEN "FPKM" END) AS "TP53_FPKM",
        MAX(CASE WHEN "gene_name" = 'CDKN1A' THEN "FPKM" END) AS "CDKN1A_FPKM",
        MAX(CASE WHEN "gene_name" = 'CCNE1'  THEN "FPKM" END) AS "CCNE1_FPKM"
    FROM expr_raw
    GROUP BY "case_barcode"
)

SELECT
    mc."case_barcode",
    e."MDM2_FPKM",
    e."TP53_FPKM",
    e."CDKN1A_FPKM",
    e."CCNE1_FPKM",
    c."demo__gender"                AS "gender",
    c."demo__age_at_index"          AS "age_at_index_years",
    c."demo__race"                  AS "race",
    c."demo__ethnicity"             AS "ethnicity",
    c."demo__vital_status"          AS "vital_status",
    c."diag__ajcc_pathologic_stage" AS "ajcc_pathologic_stage",
    c."diag__ajcc_clinical_stage"   AS "ajcc_clinical_stage"
FROM mutated_cases mc
LEFT JOIN expr_pivot e
       ON mc."case_barcode" = e."case_barcode"
LEFT JOIN TCGA.TCGA_VERSIONED."CLINICAL_GDC_R39" c
       ON c."submitter_id" = mc."case_barcode"
ORDER BY mc."case_barcode";