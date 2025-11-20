/*  RNA-seq expression (hg19 RSEM-normalized counts) and clinical data for
    bladder cancer (TCGA-BLCA) cases that carry CDKN2A mutations           */

WITH cdkn2a_mut_cases AS (          -- mutation-positive BLCA cases
    SELECT DISTINCT
           "case_barcode"
    FROM   TCGA.TCGA_VERSIONED."SOMATIC_MUTATION_HG19_MC3_2017_02"
    WHERE  "project_short_name" = 'TCGA-BLCA'
      AND  "Hugo_Symbol"       = 'CDKN2A'
),

expr AS (                           -- RNA expression for four genes
    SELECT
        "case_barcode",
        NULL             AS "sample_barcode",      -- column absent in this table
        "HGNC_gene_symbol"     AS "gene_name",
        "normalized_count"     AS "normalized_expression"
    FROM TCGA.TCGA_VERSIONED."RNASEQ_HG19_GDC_2017_02"
    WHERE "project_short_name" = 'TCGA-BLCA'
      AND "HGNC_gene_symbol" IN ('MDM2','TP53','CDKN1A','CCNE1')
),

clinical AS (                       -- clinical info (GDC Release 39)
    SELECT
        "submitter_id"                AS "case_barcode",
        "demo__gender"                AS "gender",
        "demo__race"                  AS "race",
        "demo__ethnicity"             AS "ethnicity",
        "demo__vital_status"          AS "vital_status",
        "diag__year_of_diagnosis"     AS "year_of_diagnosis",
        "diag__ajcc_pathologic_stage" AS "ajcc_pathologic_stage"
    FROM TCGA.TCGA_VERSIONED."CLINICAL_GDC_R39"
    WHERE "proj__project_id" = 'TCGA-BLCA'
)

SELECT
    e."case_barcode",
    e."gene_name",
    e."normalized_expression",
    c."gender",
    c."race",
    c."ethnicity",
    c."vital_status",
    c."year_of_diagnosis",
    c."ajcc_pathologic_stage"
FROM        expr                 e
INNER JOIN  cdkn2a_mut_cases m ON e."case_barcode" = m."case_barcode"
LEFT  JOIN  clinical         c ON e."case_barcode" = c."case_barcode"
ORDER BY    e."case_barcode",
            e."gene_name";