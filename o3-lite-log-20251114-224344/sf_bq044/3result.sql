/*  --------------------------------------------------------------------
    Bladder-cancer (TCGA-BLCA) patients with ≥1 CDKN2A mutation
    (taken from all Release-39 mutation tables that contain case barcodes),
    merged with clinical data from GDC Release-29 (which stores the
    barcode as SUBMITTER_ID) and RNA-seq FPKM-UQ expression (R35) for
    MDM2, TP53, CDKN1A, and CCNE1.
    -------------------------------------------------------------------- */

WITH cdkn2a_mut AS (   -- all BLCA cases carrying a CDKN2A mutation
    SELECT
        "case_barcode",
        LISTAGG(DISTINCT "Variant_Classification", ',') AS mutation_classifications,
        LISTAGG(DISTINCT "Variant_Type",          ',') AS mutation_types
    FROM (
        SELECT "case_barcode","Variant_Classification","Variant_Type","Hugo_Symbol","project_short_name"
          FROM TCGA.TCGA_VERSIONED.MASKED_SOMATIC_MUTATION_HG38_GDC_R39
        UNION ALL
        SELECT "case_barcode","Variant_Classification","Variant_Type","Hugo_Symbol","project_short_name"
          FROM TCGA.TCGA_VERSIONED.MASKED_SOMATIC_MUTATION_HG38_GDC_R36
        UNION ALL
        SELECT "case_barcode","Variant_Classification","Variant_Type","Hugo_Symbol","project_short_name"
          FROM TCGA.TCGA_VERSIONED.MASKED_SOMATIC_MUTATION_HG38_GDC_R35
        UNION ALL
        SELECT "case_barcode","Variant_Classification","Variant_Type","Hugo_Symbol","project_short_name"
          FROM TCGA.TCGA_VERSIONED.SOMATIC_MUTATION_HG38_GDC_R7
    )
    WHERE "project_short_name" = 'TCGA-BLCA'
      AND "Hugo_Symbol"        = 'CDKN2A'
    GROUP BY "case_barcode"
),
expr AS (                -- FPKM-UQ expression of four downstream genes
    SELECT *
    FROM (
        SELECT
            SUBSTR("sample_barcode",1,12)           AS case_barcode,
            "gene_name",
            AVG("fpkm_uq_unstranded")               AS fpkm_uq
        FROM TCGA.TCGA_VERSIONED.RNASEQ_HG38_GDC_R35
        WHERE "project_short_name" = 'TCGA-BLCA'
          AND "gene_name" IN ('MDM2','TP53','CDKN1A','CCNE1')
        GROUP BY
            SUBSTR("sample_barcode",1,12),
            "gene_name"
    )
    PIVOT (
        MAX(fpkm_uq)
        FOR "gene_name" IN ('MDM2','TP53','CDKN1A','CCNE1')
    ) p (case_barcode,
         "MDM2_FPKM_UQ",
         "TP53_FPKM_UQ",
         "CDKN1A_FPKM_UQ",
         "CCNE1_FPKM_UQ")
)
SELECT
    m."case_barcode"                        AS patient_barcode,
    m.mutation_classifications,
    m.mutation_types,
    c."demo__gender"                        AS gender,
    c."demo__vital_status"                  AS vital_status,
    c."demo__days_to_death"                 AS days_to_death,
    e."MDM2_FPKM_UQ",
    e."TP53_FPKM_UQ",
    e."CDKN1A_FPKM_UQ",
    e."CCNE1_FPKM_UQ"
FROM cdkn2a_mut m
LEFT JOIN TCGA.TCGA_VERSIONED.CLINICAL_GDC_R29 c
       ON c."submitter_id" = m."case_barcode"
LEFT JOIN expr e
       ON e.case_barcode   = m."case_barcode"
ORDER BY patient_barcode;