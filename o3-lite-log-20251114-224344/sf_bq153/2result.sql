WITH expr_igf2 AS (
    /* 1. Per-patient average of log10(normalized_count + 1) for IGF2 */
    SELECT
        "ParticipantBarcode",
        AVG(LOG(10, "normalized_count" + 1)) AS avg_log_expr
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."EBPP_ADJUSTPANCAN_ILLUMINAHISEQ_RNASEQV2_GENEXP_FILTERED"
    WHERE
        "Symbol" = 'IGF2'
        AND "normalized_count" IS NOT NULL
    GROUP BY
        "ParticipantBarcode"
),
lgg_patients AS (
    /* 2. LGG patients with valid (non-bracketed) histology codes */
    SELECT
        "bcr_patient_barcode"   AS ParticipantBarcode,
        "icd_o_3_histology"
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."CLINICAL_PANCAN_PATIENT_WITH_FOLLOWUP_FILTERED"
    WHERE
        "acronym" = 'LGG'
        AND "icd_o_3_histology" IS NOT NULL
        AND "icd_o_3_histology" NOT LIKE '[%'   -- exclude bracketed codes
)
SELECT
    lp."icd_o_3_histology"                        AS histology,
    ROUND(AVG(e.avg_log_expr), 4)                AS avg_patient_log10_expr
FROM
    lgg_patients lp
JOIN
    expr_igf2 e
    ON lp.ParticipantBarcode = e."ParticipantBarcode"
GROUP BY
    lp."icd_o_3_histology"
ORDER BY
    lp."icd_o_3_histology";