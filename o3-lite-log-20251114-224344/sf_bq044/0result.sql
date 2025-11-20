/*  ----------------------------------------------------------------------------
    For every bladder-cancer (TCGA-BLCA) patient who carries at least one
    mutation in the CDKN2A gene, return:

      – patient (case) barcode
      – the distinct Variant_Classification value(s) observed in CDKN2A
      – the distinct Variant_Type value(s) observed in CDKN2A
      – clinical attributes (gender, vital-status, days-to-death)  
        pulled from GDC Release 39 clinical table
      – FPKM expression levels (mean per case) for four “down-stream”
        genes:  MDM2, TP53, CDKN1A, and CCNE1  (RNA-seq Release 35)

    The query proceeds in three steps
      1.  Identify BLCA cases with CDKN2A mutations (R36 masked MAF,
          because it contains case barcodes).
      2.  Collect per-case gene-expression (FPKM-unstranded) for the
          four genes of interest from RNA-seq R35, collapsing possible
          multiple samples/aliquots to their average FPKM per case.
      3.  Join the mutation set to clinical data from GDC R39 and to the
          expression pivot table, reporting the requested fields.
------------------------------------------------------------------------------- */

WITH cdkn2a_mut AS (
    SELECT
        "case_barcode"                                                   AS "case_id",
        LISTAGG(DISTINCT "Variant_Classification", ', ')
            WITHIN GROUP (ORDER BY "Variant_Classification")             AS "mutation_classifications",
        LISTAGG(DISTINCT "Variant_Type", ', ')
            WITHIN GROUP (ORDER BY "Variant_Type")                       AS "mutation_types"
    FROM
        TCGA.TCGA_VERSIONED."MASKED_SOMATIC_MUTATION_HG38_GDC_R36"
    WHERE
        "project_short_name" = 'TCGA-BLCA'
        AND "Hugo_Symbol"      = 'CDKN2A'
    GROUP BY
        "case_barcode"
),

expr_raw AS (
    SELECT
        SUBSTR("sample_barcode",1,12)                                    AS "case_id",
        "gene_name",
        AVG("fpkm_unstranded")                                           AS "fpkm"          -- average in case multiple samples
    FROM
        TCGA.TCGA_VERSIONED."RNASEQ_HG38_GDC_R35"
    WHERE
        "project_short_name" = 'TCGA-BLCA'
        AND "gene_name" IN ('MDM2','TP53','CDKN1A','CCNE1')
    GROUP BY
        SUBSTR("sample_barcode",1,12),
        "gene_name"
),

expr_pivot AS (
    SELECT
        "case_id",
        MAX(CASE WHEN "gene_name" = 'MDM2'   THEN "fpkm" END) AS "MDM2_fpkm",
        MAX(CASE WHEN "gene_name" = 'TP53'   THEN "fpkm" END) AS "TP53_fpkm",
        MAX(CASE WHEN "gene_name" = 'CDKN1A' THEN "fpkm" END) AS "CDKN1A_fpkm",
        MAX(CASE WHEN "gene_name" = 'CCNE1'  THEN "fpkm" END) AS "CCNE1_fpkm"
    FROM
        expr_raw
    GROUP BY
        "case_id"
),

clin AS (
    SELECT
        /*  In Release 39 the submitter (case) barcode column is typically
            named `submitter_id`; adjust to `case_barcode` if necessary. */
        "submitter_id"                  AS "case_id",
        "demo__gender"                  AS "gender",
        "demo__vital_status"            AS "vital_status",
        "demo__days_to_death"           AS "days_to_death"
    FROM
        TCGA.TCGA_VERSIONED."CLINICAL_GDC_R39"
)

SELECT
    m."case_id",
    m."mutation_classifications",
    m."mutation_types",
    c."gender",
    c."vital_status",
    c."days_to_death",
    e."MDM2_fpkm",
    e."TP53_fpkm",
    e."CDKN1A_fpkm",
    e."CCNE1_fpkm"
FROM
    cdkn2a_mut          AS m
LEFT JOIN
    clin                AS c   ON c."case_id" = m."case_id"
LEFT JOIN
    expr_pivot          AS e   ON e."case_id" = m."case_id"
ORDER BY
    m."case_id";