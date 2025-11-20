WITH cdkn2a_mut AS (
    /* 1. BLCA cases with CDKN2A mutations (aggregate across multiple MAF tables) */
    SELECT
        LEFT("case_barcode", 12) AS case_id,
        LISTAGG(DISTINCT "Variant_Classification", ', ')
            WITHIN GROUP (ORDER BY "Variant_Classification")     AS cdkn2a_mutation_types
    FROM (
        SELECT "case_barcode", "Variant_Classification"
        FROM TCGA.TCGA_VERSIONED.MASKED_SOMATIC_MUTATION_HG38_GDC_R39
        WHERE "project_short_name" = 'TCGA-BLCA' AND "Hugo_Symbol" = 'CDKN2A'
        UNION ALL
        SELECT "case_barcode", "Variant_Classification"
        FROM TCGA.TCGA_VERSIONED.MASKED_SOMATIC_MUTATION_HG38_GDC_R36
        WHERE "project_short_name" = 'TCGA-BLCA' AND "Hugo_Symbol" = 'CDKN2A'
        UNION ALL
        SELECT "case_barcode", "Variant_Classification"
        FROM TCGA.TCGA_VERSIONED.MASKED_SOMATIC_MUTATION_HG38_GDC_R35
        WHERE "project_short_name" = 'TCGA-BLCA' AND "Hugo_Symbol" = 'CDKN2A'
        UNION ALL
        SELECT "case_barcode", "Variant_Classification"
        FROM TCGA.TCGA_VERSIONED.SOMATIC_MUTATION_HG38_GDC_R7
        WHERE "project_short_name" = 'TCGA-BLCA' AND "Hugo_Symbol" = 'CDKN2A'
    )
    GROUP BY LEFT("case_barcode", 12)
),
clinical AS (
    /* 2. Clinical details (GDC Release 39) */
    SELECT
        LEFT("submitter_id", 12) AS case_id,
        "demo__gender"           AS gender,
        "demo__vital_status"     AS vital_status,
        "demo__days_to_death"    AS days_to_death
    FROM TCGA.TCGA_VERSIONED.CLINICAL_GDC_R39
),
expr_raw AS (
    /* 3. Gene-expression (FPKM) for MDM2, TP53, CDKN1A, CCNE1 in BLCA */
    SELECT
        LEFT("sample_barcode", 12)        AS case_id,
        "gene_name"                       AS gene,        /* will be referenced unquoted (uppercase) */
        "fpkm_unstranded"                 AS fpkm
    FROM TCGA.TCGA_VERSIONED.RNASEQ_HG38_GDC_R35
    WHERE "project_short_name" = 'TCGA-BLCA'
      AND "gene_name" IN ('MDM2','TP53','CDKN1A','CCNE1')
),
expr AS (
    /* 4. Pivot to one row per case */
    SELECT
        case_id,
        MAX(CASE WHEN gene = 'MDM2'   THEN fpkm END) AS mdm2_expr,
        MAX(CASE WHEN gene = 'TP53'   THEN fpkm END) AS tp53_expr,
        MAX(CASE WHEN gene = 'CDKN1A' THEN fpkm END) AS cdkn1a_expr,
        MAX(CASE WHEN gene = 'CCNE1'  THEN fpkm END) AS ccne1_expr
    FROM expr_raw
    GROUP BY case_id
)
SELECT
    m.case_id,
    m.cdkn2a_mutation_types,
    c.gender,
    c.vital_status,
    c.days_to_death,
    e.mdm2_expr,
    e.tp53_expr,
    e.cdkn1a_expr,
    e.ccne1_expr
FROM cdkn2a_mut AS m
LEFT JOIN clinical AS c ON m.case_id = c.case_id
LEFT JOIN expr     AS e ON m.case_id = e.case_id
ORDER BY m.case_id;