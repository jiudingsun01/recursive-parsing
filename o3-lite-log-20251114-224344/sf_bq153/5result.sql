WITH igf2_expr AS (
    /* 1.  Retrieve IGF2 expression and compute log10(normalized_count + 1) */
    SELECT
        "ParticipantBarcode"                                         AS patient,
        LOG(10, "normalized_count" + 1)                              AS log_expr   -- LOG(base, x)
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."EBPP_ADJUSTPANCAN_ILLUMINAHISEQ_RNASEQV2_GENEXP_FILTERED"
    WHERE "Symbol" = 'IGF2'
      AND "normalized_count" IS NOT NULL
),
patient_avg AS (
    /* 2.  Compute per-patient average IGF2 expression */
    SELECT
        patient,
        AVG(log_expr) AS mean_log_expr
    FROM igf2_expr
    GROUP BY patient
),
lgg_clin AS (
    /* 3.  LGG clinical records with valid histology codes (exclude bracketed values) */
    SELECT
        "bcr_patient_barcode"   AS patient,
        "icd_o_3_histology"     AS histology
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."CLINICAL_PANCAN_PATIENT_WITH_FOLLOWUP_FILTERED"
    WHERE "acronym" = 'LGG'
      AND "icd_o_3_histology" IS NOT NULL
      AND "icd_o_3_histology" NOT LIKE '[%'
)
SELECT
    lc.histology                                   AS "icd_o_3_histology",
    ROUND(AVG(pa.mean_log_expr), 4)                AS "avg_patient_mean_log10_expr"
FROM lgg_clin lc
JOIN patient_avg pa
  ON lc.patient = pa.patient
GROUP BY lc.histology
ORDER BY lc.histology;