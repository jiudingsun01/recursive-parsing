/*  RNA-Seq FPKM values for MDM2, TP53, CDKN1A, and CCNE1
    in TCGA-BLCA cases that harbor at least one somatic CDKN2A
    mutation (MC3 hg19, Feb-2017).  Clinical data are taken from
    GDC Release 39.  RNA-Seq expression comes from the most recent
    hg38 data set (R40).                                                */

WITH cdkn2a_mut_cases AS (            -- BLCA cases with CDKN2A mutation
    SELECT DISTINCT
           "case_barcode"
    FROM   TCGA.TCGA_VERSIONED."SOMATIC_MUTATION_HG19_MC3_2017_02"
    WHERE  "project_short_name" = 'TCGA-BLCA'
      AND  "Hugo_Symbol"        = 'CDKN2A'
),

expr_agg AS (                         -- average FPKM per gene per case
    SELECT
        r."case_barcode",
        r."gene_name",
        AVG(r."fpkm_unstranded") AS "fpkm"
    FROM   TCGA.TCGA_VERSIONED."RNASEQ_HG38_GDC_R40"  r
    WHERE  r."project_short_name" = 'TCGA-BLCA'
      AND  r."gene_name" IN ('MDM2', 'TP53', 'CDKN1A', 'CCNE1')
    GROUP BY
        r."case_barcode",
        r."gene_name"
),

expr_pivot AS (                       -- pivot gene rows into columns
    SELECT
        "case_barcode",
        MAX(CASE WHEN "gene_name" = 'MDM2'   THEN "fpkm" END) AS "MDM2_FPKM",
        MAX(CASE WHEN "gene_name" = 'TP53'   THEN "fpkm" END) AS "TP53_FPKM",
        MAX(CASE WHEN "gene_name" = 'CDKN1A' THEN "fpkm" END) AS "CDKN1A_FPKM",
        MAX(CASE WHEN "gene_name" = 'CCNE1'  THEN "fpkm" END) AS "CCNE1_FPKM"
    FROM   expr_agg
    GROUP BY "case_barcode"
)

SELECT
    m."case_barcode"                                      AS "CASE_BARCODE",
    e."MDM2_FPKM",
    e."TP53_FPKM",
    e."CDKN1A_FPKM",
    e."CCNE1_FPKM",
    c."demo__gender"              AS "GENDER",
    c."demo__race"                AS "RACE",
    c."demo__ethnicity"           AS "ETHNICITY",
    c."demo__vital_status"        AS "VITAL_STATUS",
    c."diag__year_of_diagnosis"   AS "YEAR_OF_DIAGNOSIS",
    c."diag__ajcc_pathologic_stage" AS "AJCC_PATHOLOGIC_STAGE"
FROM   cdkn2a_mut_cases                              m
LEFT JOIN expr_pivot                                 e  ON e."case_barcode" = m."case_barcode"
LEFT JOIN TCGA.TCGA_VERSIONED."CLINICAL_GDC_R39"     c  ON c."submitter_id" = m."case_barcode"
ORDER BY m."case_barcode";