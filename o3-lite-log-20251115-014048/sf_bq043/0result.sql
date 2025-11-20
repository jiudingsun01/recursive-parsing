WITH mutated_cases AS (   -- 1. TCGA-BLCA cases with CDKN2A mutations (MC3 hg19, Feb-2017)
    SELECT DISTINCT "case_barcode"
    FROM TCGA.TCGA_VERSIONED."SOMATIC_MUTATION_HG19_MC3_2017_02"
    WHERE "project_short_name" = 'TCGA-BLCA'
      AND "Hugo_Symbol"        = 'CDKN2A'
),

expr_pivot AS (           -- 2. RNA-seq expression (GDC Release 40) for target genes, primary-tumor samples
    SELECT
        "case_barcode",
        MAX(CASE WHEN "gene_name" = 'MDM2'   THEN "fpkm_uq_unstranded" END) AS "MDM2_FPKM_UQ",
        MAX(CASE WHEN "gene_name" = 'TP53'   THEN "fpkm_uq_unstranded" END) AS "TP53_FPKM_UQ",
        MAX(CASE WHEN "gene_name" = 'CDKN1A' THEN "fpkm_uq_unstranded" END) AS "CDKN1A_FPKM_UQ",
        MAX(CASE WHEN "gene_name" = 'CCNE1'  THEN "fpkm_uq_unstranded" END) AS "CCNE1_FPKM_UQ"
    FROM TCGA.TCGA_VERSIONED."RNASEQ_HG38_GDC_R40"
    WHERE "project_short_name" = 'TCGA-BLCA'
      AND "gene_name" IN ('MDM2','TP53','CDKN1A','CCNE1')
      AND "sample_barcode" LIKE '%-01A%'   -- primary tumor samples
    GROUP BY "case_barcode"
),

clin AS (                 -- 3. Clinical data (GDC Release 39)
    SELECT
        "submitter_id"            AS "case_barcode",
        MAX("demo__gender")       AS "gender",
        MAX("demo__race")         AS "race",
        MAX("demo__ethnicity")    AS "ethnicity",
        MAX("demo__vital_status") AS "vital_status",
        MAX("demo__days_to_death") AS "days_to_death",
        MAX("diag__year_of_diagnosis") AS "year_of_diagnosis"
    FROM TCGA.TCGA_VERSIONED."CLINICAL_GDC_R39"
    WHERE "proj__project_id" = 'TCGA-BLCA'
    GROUP BY "submitter_id"
)

-- 4. Final result: expression + clinical for CDKN2A-mutant BLCA cases
SELECT
    m."case_barcode",
    ROUND(e."MDM2_FPKM_UQ", 4)   AS "MDM2_FPKM_UQ",
    ROUND(e."TP53_FPKM_UQ", 4)   AS "TP53_FPKM_UQ",
    ROUND(e."CDKN1A_FPKM_UQ",4)  AS "CDKN1A_FPKM_UQ",
    ROUND(e."CCNE1_FPKM_UQ",4)   AS "CCNE1_FPKM_UQ",
    c."gender",
    c."race",
    c."ethnicity",
    c."vital_status",
    c."days_to_death",
    c."year_of_diagnosis"
FROM mutated_cases m
LEFT JOIN expr_pivot e ON m."case_barcode" = e."case_barcode"
LEFT JOIN clin c        ON m."case_barcode" = c."case_barcode"
ORDER BY m."case_barcode";