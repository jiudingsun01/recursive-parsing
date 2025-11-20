WITH mutated_cases AS (      /* BLCA patients with CDKN2A mutations (Masked-Somatic, R36) */
    SELECT
        SUBSTR("case_barcode",1,12)                                              AS patient_barcode,
        LISTAGG(DISTINCT "Variant_Classification", ',')
            WITHIN   GROUP (ORDER BY "Variant_Classification")                   AS cdkn2a_variant_classifications,
        LISTAGG(DISTINCT "Variant_Type", ',')
            WITHIN   GROUP (ORDER BY "Variant_Type")                             AS cdkn2a_variant_types
    FROM TCGA.TCGA_VERSIONED.MASKED_SOMATIC_MUTATION_HG38_GDC_R36
    WHERE "project_short_name" = 'TCGA-BLCA'
      AND "Hugo_Symbol"      = 'CDKN2A'
    GROUP BY SUBSTR("case_barcode",1,12)
),

expr AS (                   /* Gene-expression (FPKM) of 4 downstream genes (RNA-Seq, R35) */
    SELECT
        SUBSTR("sample_barcode",1,12)                                            AS patient_barcode,
        MAX(CASE WHEN "gene_name" = 'MDM2'   THEN "fpkm_unstranded" END) AS mdm2_fpkm,
        MAX(CASE WHEN "gene_name" = 'TP53'   THEN "fpkm_unstranded" END) AS tp53_fpkm,
        MAX(CASE WHEN "gene_name" = 'CDKN1A' THEN "fpkm_unstranded" END) AS cdkn1a_fpkm,
        MAX(CASE WHEN "gene_name" = 'CCNE1'  THEN "fpkm_unstranded" END) AS ccne1_fpkm
    FROM TCGA.TCGA_VERSIONED.RNASEQ_HG38_GDC_R35
    WHERE "project_short_name" = 'TCGA-BLCA'
      AND "gene_name" IN ('MDM2','TP53','CDKN1A','CCNE1')
    GROUP BY SUBSTR("sample_barcode",1,12)
),

clin AS (                   /* Clinical information (GDC Release 39) */
    SELECT
        SUBSTR("submitter_id",1,12)                                              AS patient_barcode,
        "demo__gender"      AS gender,
        "demo__vital_status" AS vital_status,
        "demo__days_to_death" AS days_to_death
    FROM TCGA.TCGA_VERSIONED.CLINICAL_GDC_R39
)

SELECT
    m.patient_barcode,
    m.cdkn2a_variant_classifications,
    m.cdkn2a_variant_types,
    c.gender,
    c.vital_status,
    c.days_to_death,
    e.mdm2_fpkm,
    e.tp53_fpkm,
    e.cdkn1a_fpkm,
    e.ccne1_fpkm
FROM mutated_cases m
LEFT JOIN clin c  ON c.patient_barcode  = m.patient_barcode
LEFT JOIN expr e  ON e.patient_barcode  = m.patient_barcode
ORDER BY m.patient_barcode;