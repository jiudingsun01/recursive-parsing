WITH patient_igf2 AS (
    SELECT
        "ParticipantBarcode"                                                   AS "patient_id",
        AVG(LOG(10, "normalized_count" + 1))                                   AS "patient_mean_log10_expr"
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED.EBPP_ADJUSTPANCAN_ILLUMINAHISEQ_RNASEQV2_GENEXP_FILTERED
    WHERE "Study" = 'LGG'
      AND "Symbol" = 'IGF2'
      AND "normalized_count" IS NOT NULL
    GROUP BY "ParticipantBarcode"
)

SELECT
    c."icd_o_3_histology",
    ROUND(AVG(p."patient_mean_log10_expr"), 4)                                 AS "avg_patient_mean_log10_expr"
FROM patient_igf2 p
JOIN PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED.CLINICAL_PANCAN_PATIENT_WITH_FOLLOWUP_FILTERED c
  ON p."patient_id" = c."bcr_patient_barcode"
WHERE c."icd_o_3_histology" IS NOT NULL
  AND c."icd_o_3_histology" NOT LIKE '%[%'
GROUP BY c."icd_o_3_histology"
ORDER BY c."icd_o_3_histology";