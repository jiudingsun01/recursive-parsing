/*  Bladder-cancer (TCGA-BLCA) patients with CDKN2A mutations
    – mutation class / type  (masked MAF, GDC Release 36)
    – clinical data (gender, vital-status, days_to_death) from CLINICAL_GDC_R39
    – expression (FPKM-unstranded, GDC Release 35) for MDM2, TP53, CDKN1A, CCNE1
*/

WITH cdkn2a_mut AS (            -- 1. CDKN2A mutations in BLCA
    SELECT
        LEFT("case_barcode", 12)             AS patient_id,
        "Variant_Classification",
        "Variant_Type"
    FROM TCGA.TCGA_VERSIONED."MASKED_SOMATIC_MUTATION_HG38_GDC_R36"
    WHERE "project_short_name" = 'TCGA-BLCA'
      AND "Hugo_Symbol"        = 'CDKN2A'
),
mut_per_patient AS (            -- 2. Aggregate mutation info per patient
    SELECT
        patient_id,
        LISTAGG(DISTINCT "Variant_Classification", ', ')
            WITHIN GROUP (ORDER BY "Variant_Classification") AS mutation_classifications,
        LISTAGG(DISTINCT "Variant_Type", ', ')
            WITHIN GROUP (ORDER BY "Variant_Type")           AS mutation_types
    FROM cdkn2a_mut
    GROUP BY patient_id
),
clinical_r39 AS (               -- 3. Clinical data (Release 39)
    SELECT
        LEFT("submitter_id", 12) AS patient_id,
        "demo__gender"          AS gender,
        "demo__vital_status"    AS vital_status,
        "demo__days_to_death"   AS days_to_death
    FROM TCGA.TCGA_VERSIONED."CLINICAL_GDC_R39"
),
expr_base AS (                  -- 4. Expression of 4 genes in BLCA (Release 35)
    SELECT
        LEFT("sample_barcode", 12)                    AS patient_id,
        "gene_name"                                   AS gene,
        AVG("fpkm_unstranded")                        AS fpkm
    FROM TCGA.TCGA_VERSIONED."RNASEQ_HG38_GDC_R35"
    WHERE "project_short_name" = 'TCGA-BLCA'
      AND "gene_name" IN ('MDM2','TP53','CDKN1A','CCNE1')
    GROUP BY LEFT("sample_barcode", 12), "gene_name"
),
expr AS (                       -- 5. Pivot expression to one row per patient
    SELECT
        patient_id,
        MAX(CASE WHEN gene = 'MDM2'   THEN fpkm END) AS mdm2_fpkm,
        MAX(CASE WHEN gene = 'TP53'   THEN fpkm END) AS tp53_fpkm,
        MAX(CASE WHEN gene = 'CDKN1A' THEN fpkm END) AS cdkn1a_fpkm,
        MAX(CASE WHEN gene = 'CCNE1'  THEN fpkm END) AS ccne1_fpkm
    FROM expr_base
    GROUP BY patient_id
)
SELECT
    m.patient_id,
    m.mutation_classifications,
    m.mutation_types,
    c.gender,
    c.vital_status,
    c.days_to_death,
    e.mdm2_fpkm,
    e.tp53_fpkm,
    e.cdkn1a_fpkm,
    e.ccne1_fpkm
FROM mut_per_patient   m
LEFT JOIN clinical_r39 c ON m.patient_id = c.patient_id
LEFT JOIN expr         e ON m.patient_id = e.patient_id
ORDER BY m.patient_id;