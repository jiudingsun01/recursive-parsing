WITH expr AS (
    /* Per-patient average log10(normalized_count + 1) expression for IGF2 */
    SELECT
        "ParticipantBarcode",
        AVG(LOG(10, "normalized_count" + 1)) AS "patient_avg_log10_expr"
    FROM
        "PANCANCER_ATLAS_1"."PANCANCER_ATLAS_FILTERED"."EBPP_ADJUSTPANCAN_ILLUMINAHISEQ_RNASEQV2_GENEXP_FILTERED"
    WHERE
        "Study" = 'LGG'
        AND "Symbol" = 'IGF2'
        AND "normalized_count" IS NOT NULL
    GROUP BY
        "ParticipantBarcode"
),
lgg_clin AS (
    /* LGG clinical data with acceptable histology codes */
    SELECT
        "bcr_patient_barcode"      AS "ParticipantBarcode",
        "icd_o_3_histology"
    FROM
        "PANCANCER_ATLAS_1"."PANCANCER_ATLAS_FILTERED"."CLINICAL_PANCAN_PATIENT_WITH_FOLLOWUP_FILTERED"
    WHERE
        "acronym" = 'LGG'
        AND "icd_o_3_histology" IS NOT NULL
        AND "icd_o_3_histology" NOT LIKE '[%'          -- exclude bracketed entries
)
SELECT
    l."icd_o_3_histology",
    ROUND(AVG(e."patient_avg_log10_expr"), 4) AS "avg_patient_log10_expr"
FROM
    lgg_clin l
JOIN
    expr e
    ON l."ParticipantBarcode" = e."ParticipantBarcode"
GROUP BY
    l."icd_o_3_histology"
ORDER BY
    "avg_patient_log10_expr" DESC;