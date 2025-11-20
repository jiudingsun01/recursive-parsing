WITH patient_igf2 AS (
    /* Per-patient average log10(normalized_count + 1) expression of IGF2 */
    SELECT
        "ParticipantBarcode" AS PARTICIPANTBARCODE,
        AVG(LOG(10, "normalized_count" + 1)) AS PATIENT_AVG_LOG10_EXPR
    FROM
        PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED.EBPP_ADJUSTPANCAN_ILLUMINAHISEQ_RNASEQV2_GENEXP_FILTERED
    WHERE
        "Study" = 'LGG'
        AND "Symbol" = 'IGF2'
        AND "normalized_count" IS NOT NULL
    GROUP BY
        "ParticipantBarcode"
),
lgg_histology AS (
    /* LGG patients with valid (non-bracketed) histology codes */
    SELECT DISTINCT
        "bcr_patient_barcode" AS PARTICIPANTBARCODE,
        "icd_o_3_histology"   AS HISTOLOGY
    FROM
        PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED.CLINICAL_PANCAN_PATIENT_WITH_FOLLOWUP_FILTERED
    WHERE
        "acronym" = 'LGG'
        AND "icd_o_3_histology" IS NOT NULL
        AND "icd_o_3_histology" NOT LIKE '[%'   -- exclude bracketed values
)
SELECT
    h.HISTOLOGY,
    ROUND(AVG(p.PATIENT_AVG_LOG10_EXPR), 4) AS AVG_PATIENT_LOG10_IGF2_EXPRESSION
FROM
    lgg_histology h
JOIN
    patient_igf2 p
ON
    h.PARTICIPANTBARCODE = p.PARTICIPANTBARCODE
GROUP BY
    h.HISTOLOGY
ORDER BY
    h.HISTOLOGY;