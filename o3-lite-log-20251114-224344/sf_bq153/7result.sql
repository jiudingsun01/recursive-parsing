WITH igf2_exp AS (
    -- 1.  Get log10(normalized_count + 1) for IGF2 in LGG samples
    SELECT
        "ParticipantBarcode",
        LOG(10, "normalized_count" + 1) AS log_expr           -- log base 10
    FROM
        PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."EBPP_ADJUSTPANCAN_ILLUMINAHISEQ_RNASEQV2_GENEXP_FILTERED"
    WHERE
        "Study" = 'LGG'
        AND "Symbol" = 'IGF2'
        AND "normalized_count" IS NOT NULL
),
per_patient_avg AS (
    -- 2.  Compute per-patient average expression (log10 scale)
    SELECT
        "ParticipantBarcode",
        AVG(log_expr) AS patient_avg_log_expr
    FROM
        igf2_exp
    GROUP BY
        "ParticipantBarcode"
),
joined AS (
    -- 3.  Attach histology info, exclude values containing brackets
    SELECT
        c."icd_o_3_histology",
        p.patient_avg_log_expr
    FROM
        PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."CLINICAL_PANCAN_PATIENT_WITH_FOLLOWUP_FILTERED"  c
        JOIN per_patient_avg p
          ON c."bcr_patient_barcode" = p."ParticipantBarcode"
    WHERE
        c."icd_o_3_histology" IS NOT NULL
        AND c."icd_o_3_histology" NOT LIKE '%[%'  -- exclude bracketed values
)
-- 4.  Average of per-patient averages for each histology
SELECT
    "icd_o_3_histology",
    ROUND(AVG(patient_avg_log_expr), 4) AS avg_patient_avg_log10_expr
FROM
    joined
GROUP BY
    "icd_o_3_histology"
ORDER BY
    avg_patient_avg_log10_expr DESC;