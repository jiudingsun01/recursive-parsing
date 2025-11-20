/*  Bladder-cancer patients (TCGA-BLCA) who carry CDKN2A mutations:
    – mutation classes & types (from masked somatic-mutation rel-36)
    – clinical info (gender / vital-status / days-to-death) from GDC Release-39
    – expression (TPM) of downstream genes MDM2, TP53, CDKN1A, CCNE1 (RNA-seq rel-35)  */

WITH cdkn2a_mut AS (
    /* patients with any CDKN2A mutation */
    SELECT
        "case_barcode"                                                   AS "PATIENT_BARCODE",
        LISTAGG(DISTINCT "Variant_Classification", '; ') 
                 WITHIN GROUP (ORDER BY "Variant_Classification")        AS "CDKN2A_VARIANT_CLASSIFICATIONS",
        LISTAGG(DISTINCT "Variant_Type", '; ') 
                 WITHIN GROUP (ORDER BY "Variant_Type")                  AS "CDKN2A_VARIANT_TYPES"
    FROM TCGA.TCGA_VERSIONED."MASKED_SOMATIC_MUTATION_HG38_GDC_R36"
    WHERE "project_short_name" = 'TCGA-BLCA'
      AND "Hugo_Symbol" = 'CDKN2A'
    GROUP BY "case_barcode"
),
expr_raw AS (
    /* TPM expression values for the four genes of interest */
    SELECT
        SUBSTR("sample_barcode",1,12)                                    AS "PATIENT_BARCODE",
        "gene_name",
        AVG("tpm_unstranded")                                            AS "AVG_TPM"
    FROM TCGA.TCGA_VERSIONED."RNASEQ_HG38_GDC_R35"
    WHERE "project_short_name" = 'TCGA-BLCA'
      AND "gene_name" IN ('MDM2','TP53','CDKN1A','CCNE1')
    GROUP BY SUBSTR("sample_barcode",1,12), "gene_name"
),
expr_pivot AS (
    /* pivot the four genes to separate columns */
    SELECT
        "PATIENT_BARCODE",
        ROUND(MAX(CASE WHEN "gene_name" = 'MDM2'   THEN "AVG_TPM" END),4)  AS "MDM2_EXPR",
        ROUND(MAX(CASE WHEN "gene_name" = 'TP53'   THEN "AVG_TPM" END),4)  AS "TP53_EXPR",
        ROUND(MAX(CASE WHEN "gene_name" = 'CDKN1A' THEN "AVG_TPM" END),4)  AS "CDKN1A_EXPR",
        ROUND(MAX(CASE WHEN "gene_name" = 'CCNE1'  THEN "AVG_TPM" END),4)  AS "CCNE1_EXPR"
    FROM expr_raw
    GROUP BY "PATIENT_BARCODE"
)
SELECT
    m."PATIENT_BARCODE",
    m."CDKN2A_VARIANT_CLASSIFICATIONS",
    m."CDKN2A_VARIANT_TYPES",
    c."demo__gender"                                                    AS "GENDER",
    c."demo__vital_status"                                              AS "VITAL_STATUS",
    c."demo__days_to_death"                                             AS "DAYS_TO_DEATH",
    e."MDM2_EXPR",
    e."TP53_EXPR",
    e."CDKN1A_EXPR",
    e."CCNE1_EXPR"
FROM cdkn2a_mut               AS m
LEFT JOIN TCGA.TCGA_VERSIONED."CLINICAL_GDC_R39"  AS c
       ON c."submitter_id" = m."PATIENT_BARCODE"          -- Release-39 clinical data
LEFT JOIN expr_pivot           AS e
       ON e."PATIENT_BARCODE" = m."PATIENT_BARCODE"
ORDER BY m."PATIENT_BARCODE";