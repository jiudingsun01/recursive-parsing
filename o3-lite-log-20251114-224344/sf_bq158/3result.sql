WITH clinical_brca AS (
    SELECT
        DISTINCT "bcr_patient_barcode"    AS patient_barcode,
        "histological_type"
    FROM
        PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED.CLINICAL_PANCAN_PATIENT_WITH_FOLLOWUP_FILTERED
    WHERE
        "acronym" = 'BRCA'
        AND "histological_type" IS NOT NULL
),
cdh1_mut_brca AS (
    SELECT
        DISTINCT "ParticipantBarcode"     AS patient_barcode
    FROM
        PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED.MC3_MAF_V5_ONE_PER_TUMOR_SAMPLE
    WHERE
        "Study" = 'BRCA'
        AND "Hugo_Symbol" = 'CDH1'
        AND ( "FILTER" = 'PASS' OR "FILTER" IS NULL )
),
summary AS (
    SELECT
        cb."histological_type",
        COUNT(DISTINCT cb.patient_barcode)                                AS total_patients,
        COUNT(DISTINCT cm.patient_barcode)                                AS mutated_patients,
        (COUNT(DISTINCT cm.patient_barcode) * 100.0) 
          / COUNT(DISTINCT cb.patient_barcode)                            AS percentage_mutated
    FROM
        clinical_brca cb
        LEFT JOIN cdh1_mut_brca cm
            ON cb.patient_barcode = cm.patient_barcode
    GROUP BY
        cb."histological_type"
)
SELECT
    "histological_type",
    mutated_patients,
    total_patients,
    ROUND(percentage_mutated, 4) AS percentage_mutated
FROM
    summary
ORDER BY
    percentage_mutated DESC
LIMIT 5;