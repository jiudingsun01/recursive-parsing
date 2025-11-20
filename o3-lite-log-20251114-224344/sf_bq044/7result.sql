WITH cdkn2a_mut AS (   -- 1) BLCA patients with CDKN2A mutations (use table that includes case_barcode)
    SELECT DISTINCT
        SUBSTR("case_barcode",1,12)              AS "case_barcode",     -- TCGA case ID (first 12 chars)
        "Variant_Classification",                -- e.g. Missense_Mutation, Nonsense_Mutation
        "Variant_Type"                           -- e.g. SNP, DEL, INS
    FROM TCGA.TCGA_VERSIONED.MASKED_SOMATIC_MUTATION_HG38_GDC_R36
    WHERE "project_short_name" = 'TCGA-BLCA'
      AND "Hugo_Symbol"       = 'CDKN2A'
),
clinical_r39 AS (      -- 2) clinical info from GDC Release 39
    SELECT DISTINCT
        COALESCE(SUBSTR("submitter_id",1,12),            -- preferred (usually TCGA-XX-XXXX)
                 SUBSTR("case_id",1,12))      AS "case_barcode",
        "demo__gender"       AS "gender",
        "demo__vital_status" AS "vital_status",
        CAST("demo__days_to_death" AS NUMBER) AS "days_to_death"
    FROM TCGA.TCGA_VERSIONED.CLINICAL_GDC_R39
),
expr AS (               -- 3) gene-expression (TPM) for four downstream genes
    SELECT
        SUBSTR("sample_barcode",1,12) AS "case_barcode",
        MAX(CASE WHEN "gene_name" = 'MDM2'   THEN "tpm_unstranded" END) AS "MDM2_expr",
        MAX(CASE WHEN "gene_name" = 'TP53'   THEN "tpm_unstranded" END) AS "TP53_expr",
        MAX(CASE WHEN "gene_name" = 'CDKN1A' THEN "tpm_unstranded" END) AS "CDKN1A_expr",
        MAX(CASE WHEN "gene_name" = 'CCNE1'  THEN "tpm_unstranded" END) AS "CCNE1_expr"
    FROM TCGA.TCGA_VERSIONED.RNASEQ_HG38_GDC_R35
    WHERE "project_short_name" = 'TCGA-BLCA'
      AND "gene_name" IN ('MDM2','TP53','CDKN1A','CCNE1')
    GROUP BY SUBSTR("sample_barcode",1,12)
)
SELECT
    m."case_barcode",
    m."Variant_Classification",
    m."Variant_Type",
    c."gender",
    c."vital_status",
    c."days_to_death",
    e."MDM2_expr",
    e."TP53_expr",
    e."CDKN1A_expr",
    e."CCNE1_expr"
FROM cdkn2a_mut  AS m
LEFT JOIN clinical_r39 AS c ON m."case_barcode" = c."case_barcode"
LEFT JOIN expr         AS e ON m."case_barcode" = e."case_barcode"
ORDER BY
    m."case_barcode",
    m."Variant_Classification",
    m."Variant_Type";