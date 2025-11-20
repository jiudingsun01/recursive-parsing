/* =======================================================================
   Bladder-cancer (TCGA-BLCA) patients that harbor a CDKN2A mutation
   (searching across all masked-somatic mutation MAFs that belong to the
   GDC HG38 releases R34, R35, R36, and R39), together with their
   demographics/outcome from the GDC Release-39 clinical table and the
   FPKM gene-expression levels (RNA-Seq HG38 R35) of the four downstream
   genes (MDM2, TP53, CDKN1A, CCNE1).
   -----------------------------------------------------------------------
   Output columns
     patient_barcode          – TCGA case barcode (first 12 chars)
     variant_classifications  – distinct Variant_Classification list
     variant_types            – distinct Variant_Type list
     gender                   – clinical gender
     vital_status             – Alive / Dead
     days_to_death            – days_to_death from clinical table
     mdm2_fpkm, tp53_fpkm,
     cdkn1a_fpkm, ccne1_fpkm  – gene expression values
   ======================================================================= */
WITH union_mutations AS (          /* gather mutations from four masked-somatic MAF releases */
    SELECT "project_short_name",
           "case_barcode",
           "Hugo_Symbol",
           "Variant_Classification",
           "Variant_Type"
    FROM TCGA.TCGA_VERSIONED.MASKED_SOMATIC_MUTATION_HG38_GDC_R39
    UNION ALL
    SELECT "project_short_name",
           "case_barcode",
           "Hugo_Symbol",
           "Variant_Classification",
           "Variant_Type"
    FROM TCGA.TCGA_VERSIONED.MASKED_SOMATIC_MUTATION_HG38_GDC_R36
    UNION ALL
    SELECT "project_short_name",
           "case_barcode",
           "Hugo_Symbol",
           "Variant_Classification",
           "Variant_Type"
    FROM TCGA.TCGA_VERSIONED.MASKED_SOMATIC_MUTATION_HG38_GDC_R35
    UNION ALL
    SELECT "project_short_name",
           "case_barcode",
           "Hugo_Symbol",
           "Variant_Classification",
           "Variant_Type"
    FROM TCGA.TCGA_VERSIONED.MASKED_SOMATIC_MUTATION_HG38_GDC_R34
),
cdkn2a_mut AS (                    /* BLCA cases with CDKN2A mutations                         */
    SELECT
        "case_barcode"                                       AS patient_barcode,
        LISTAGG(DISTINCT "Variant_Classification", ', ')
            WITHIN GROUP (ORDER BY "Variant_Classification") AS variant_classifications,
        LISTAGG(DISTINCT "Variant_Type", ', ')
            WITHIN GROUP (ORDER BY "Variant_Type")           AS variant_types
    FROM union_mutations
    WHERE "project_short_name" = 'TCGA-BLCA'
      AND UPPER("Hugo_Symbol") = 'CDKN2A'
    GROUP BY "case_barcode"
),
expr_raw AS (                     /* RNA-Seq FPKM values (R35) for selected genes             */
    SELECT
        SUBSTR("sample_barcode", 1, 12)  AS patient_barcode,
        UPPER("gene_name")               AS gene_name,
        "fpkm_unstranded"                AS fpkm_value
    FROM TCGA.TCGA_VERSIONED.RNASEQ_HG38_GDC_R35
    WHERE "project_short_name" = 'TCGA-BLCA'
      AND UPPER("gene_name") IN ('MDM2', 'TP53', 'CDKN1A', 'CCNE1')
),
expr_pivot AS (                   /* pivot to one row per patient with four gene columns      */
    SELECT
        patient_barcode,
        MAX(CASE WHEN gene_name = 'MDM2'   THEN fpkm_value END) AS mdm2_fpkm,
        MAX(CASE WHEN gene_name = 'TP53'   THEN fpkm_value END) AS tp53_fpkm,
        MAX(CASE WHEN gene_name = 'CDKN1A' THEN fpkm_value END) AS cdkn1a_fpkm,
        MAX(CASE WHEN gene_name = 'CCNE1'  THEN fpkm_value END) AS ccne1_fpkm
    FROM expr_raw
    GROUP BY patient_barcode
)
SELECT
    m.patient_barcode,
    m.variant_classifications,
    m.variant_types,
    c."demo__gender"        AS gender,
    c."demo__vital_status"  AS vital_status,
    c."demo__days_to_death" AS days_to_death,
    e.mdm2_fpkm,
    e.tp53_fpkm,
    e.cdkn1a_fpkm,
    e.ccne1_fpkm
FROM cdkn2a_mut AS m
LEFT JOIN TCGA.TCGA_VERSIONED.CLINICAL_GDC_R39 AS c
       ON c."submitter_id" = m.patient_barcode          /* submitter_id = TCGA case barcode (12 chars) */
LEFT JOIN expr_pivot AS e
       ON e.patient_barcode = m.patient_barcode
ORDER BY m.patient_barcode;