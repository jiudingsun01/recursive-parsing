/*  RNA expression (normalized counts, hg19 RSEM) for MDM2, TP53, CDKN1A, CCNE1
    in bladder cancer (TCGA-BLCA) cases that carry CDKN2A somatic mutations.
    Clinical annotations are taken from GDC Release 39.                            */

WITH mutated_cases AS (          -- 1. BLCA cases with CDKN2A mutations
    SELECT DISTINCT
           "case_barcode" AS "CASE_BARCODE"
    FROM   TCGA.TCGA_VERSIONED.SOMATIC_MUTATION_HG19_MC3_2017_02
    WHERE  "project_short_name" = 'TCGA-BLCA'
      AND  "Hugo_Symbol"        = 'CDKN2A'
),
expr_gene AS (                   -- 2. RNA-seq expression (hg19, RSEM normalized)
    SELECT
        "case_barcode"                    AS "CASE_BARCODE",
        UPPER("HGNC_gene_symbol")         AS "GENE",
        "normalized_count"                AS "NORMALIZED_COUNT"
    FROM   TCGA.TCGA_VERSIONED.RNASEQ_HG19_GDC_2017_02
    WHERE  "project_short_name" = 'TCGA-BLCA'
      AND  UPPER("HGNC_gene_symbol") IN ('MDM2','TP53','CDKN1A','CCNE1')
),
clin AS (                        -- 3. Clinical data (GDC R39)
    SELECT
        "submitter_id"                 AS "CASE_BARCODE",
        "primary_site",
        "disease_type",
        "demo__gender"                 AS "GENDER",
        "demo__race"                   AS "RACE",
        "demo__ethnicity"              AS "ETHNICITY",
        "demo__vital_status"           AS "VITAL_STATUS",
        "diag__year_of_diagnosis"      AS "YEAR_OF_DIAGNOSIS",
        "diag__ajcc_pathologic_stage"  AS "AJCC_PATHOLOGIC_STAGE",
        "diag__ajcc_clinical_stage"    AS "AJCC_CLINICAL_STAGE",
        "demo__days_to_death"          AS "DAYS_TO_DEATH"
    FROM   TCGA.TCGA_VERSIONED.CLINICAL_GDC_R39
    WHERE  "proj__project_id" = 'TCGA-BLCA'
)

SELECT
       mc."CASE_BARCODE",
       eg."GENE",
       ROUND(eg."NORMALIZED_COUNT", 4)          AS "NORMALIZED_COUNT",
       c."primary_site"                         AS "PRIMARY_SITE",
       c."disease_type"                         AS "DISEASE_TYPE",
       c."GENDER",
       c."RACE",
       c."ETHNICITY",
       c."VITAL_STATUS",
       c."YEAR_OF_DIAGNOSIS",
       c."AJCC_PATHOLOGIC_STAGE",
       c."AJCC_CLINICAL_STAGE",
       c."DAYS_TO_DEATH"
FROM   mutated_cases          mc
JOIN   expr_gene             eg ON eg."CASE_BARCODE" = mc."CASE_BARCODE"
LEFT JOIN clin               c  ON c."CASE_BARCODE"  = mc."CASE_BARCODE"
ORDER BY
       mc."CASE_BARCODE",
       eg."GENE";