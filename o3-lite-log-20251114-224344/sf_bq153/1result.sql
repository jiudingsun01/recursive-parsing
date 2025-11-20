WITH lgg_patients AS (
    SELECT
        "bcr_patient_barcode" AS patient_id,
        "icd_o_3_histology"   AS histology
    FROM
        PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED.CLINICAL_PANCAN_PATIENT_WITH_FOLLOWUP_FILTERED
    WHERE
        "acronym" = 'LGG'
        AND "icd_o_3_histology" IS NOT NULL
        AND "icd_o_3_histology" NOT LIKE '[%'           -- exclude values enclosed in square brackets
        AND "icd_o_3_histology" NOT LIKE '%]'           -- (handles trailing bracket just in case)
),
igf2_expr_per_patient AS (
    SELECT
        "ParticipantBarcode" AS patient_id,
        AVG( LOG( "normalized_count" + 1 , 10 ) ) AS patient_avg_log_expr   -- log10(x+1)
    FROM
        PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED.EBPP_ADJUSTPANCAN_ILLUMINAHISEQ_RNASEQV2_GENEXP_FILTERED
    WHERE
        "Symbol" = 'IGF2'
        AND "normalized_count" IS NOT NULL
    GROUP BY
        "ParticipantBarcode"
),
combined AS (
    SELECT
        lp.histology,
        ie.patient_avg_log_expr
    FROM
        lgg_patients lp
    JOIN
        igf2_expr_per_patient ie
      ON lp.patient_id = ie.patient_id
)
SELECT
    histology AS "icd_o_3_histology",
    ROUND( AVG( patient_avg_log_expr ), 4 ) AS "avg_patient_log10_normalized_count_plus1"
FROM
    combined
GROUP BY
    histology
ORDER BY
    histology;