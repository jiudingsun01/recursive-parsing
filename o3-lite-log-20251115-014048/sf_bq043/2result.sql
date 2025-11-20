/*  Retrieve RNA-Seq expression (normalized_count) for MDM2, TP53, CDKN1A, CCNE1
    in TCGA-BLCA cases that harbor CDKN2A somatic mutations (MC3 hg19, Feb-2017),
    together with clinical information from GDC Release 39.                         */

WITH mutated_cases AS (                       -- 1. BLCA cases with CDKN2A mutation
    SELECT DISTINCT
           "case_barcode"
    FROM   TCGA.TCGA_VERSIONED."SOMATIC_MUTATION_HG19_MC3_2017_02"
    WHERE  "project_short_name" = 'TCGA-BLCA'
      AND  "Hugo_Symbol"        = 'CDKN2A'
),
expr AS (                                     -- 2. Gene-level expression (hg19 RNASEQ table)
    SELECT
        "case_barcode",
        "HGNC_gene_symbol"            AS "gene_name",
        AVG("normalized_count")       AS "normalized_count"
    FROM   TCGA.TCGA_VERSIONED."RNASEQ_HG19_GDC_2017_02"
    WHERE  "project_short_name" = 'TCGA-BLCA'
      AND  "HGNC_gene_symbol" IN ('MDM2','TP53','CDKN1A','CCNE1')
    GROUP BY "case_barcode","HGNC_gene_symbol"
),
clin AS (                                     -- 3. Clinical data (GDC R39)
    SELECT
        "submitter_id"                   AS "case_barcode",
        "demo__gender"                  AS "gender",
        "demo__race"                    AS "race",
        "demo__ethnicity"               AS "ethnicity",
        "demo__age_at_index"            AS "age_at_index_years",
        "diag__year_of_diagnosis"       AS "year_of_diagnosis",
        "diag__ajcc_pathologic_stage"   AS "ajcc_pathologic_stage",
        "demo__vital_status"            AS "vital_status"
    FROM  TCGA.TCGA_VERSIONED."CLINICAL_GDC_R39"
    WHERE "proj__project_id" = 'TCGA-BLCA'
)
-- 4. Combine expression with clinical data for mutated cases
SELECT
       e."case_barcode",
       e."gene_name",
       ROUND(e."normalized_count",4)       AS "normalized_count",
       c."gender",
       c."race",
       c."ethnicity",
       c."age_at_index_years",
       c."year_of_diagnosis",
       c."ajcc_pathologic_stage",
       c."vital_status"
FROM   expr            e
JOIN   mutated_cases   m ON e."case_barcode" = m."case_barcode"
LEFT JOIN clin         c ON e."case_barcode" = c."case_barcode"
ORDER BY e."case_barcode", e."gene_name";