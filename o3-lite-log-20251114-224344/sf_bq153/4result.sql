WITH igf2_per_patient AS (
    -- Per-patient average of log10(IGF2 expression + 1) for LGG
    SELECT
        "ParticipantBarcode",
        AVG(LOG("normalized_count" + 1, 10)) AS "avg_log10_expr"
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."EBPP_ADJUSTPANCAN_ILLUMINAHISEQ_RNASEQV2_GENEXP_FILTERED"
    WHERE
        "Symbol" = 'IGF2'
        AND "Study" = 'LGG'
        AND "normalized_count" IS NOT NULL
    GROUP BY
        "ParticipantBarcode"
),
lgg_clinical AS (
    -- LGG clinical data with valid (non-bracketed) histology codes
    SELECT
        "bcr_patient_barcode" AS "ParticipantBarcode",
        "icd_o_3_histology"
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."CLINICAL_PANCAN_PATIENT_WITH_FOLLOWUP_FILTERED"
    WHERE
        "acronym" = 'LGG'
        AND "icd_o_3_histology" IS NOT NULL
        AND "icd_o_3_histology" NOT LIKE '%[%'
)
-- Final aggregation: mean of per-patient averages, per histology type
SELECT
    c."icd_o_3_histology",
    ROUND(AVG(p."avg_log10_expr"), 4) AS "mean_patient_avg_log10_IGF2_expr"
FROM
    lgg_clinical c
JOIN
    igf2_per_patient p
ON
    c."ParticipantBarcode" = p."ParticipantBarcode"
GROUP BY
    c."icd_o_3_histology"
ORDER BY
    c."icd_o_3_histology";