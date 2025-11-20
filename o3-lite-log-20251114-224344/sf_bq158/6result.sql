WITH clinical_brca AS (
    SELECT
        "bcr_patient_barcode"   AS patient_id,
        "histological_type"
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."CLINICAL_PANCAN_PATIENT_WITH_FOLLOWUP_FILTERED"
    WHERE "acronym" = 'BRCA'
      AND "histological_type" IS NOT NULL
),
cdh1_mut AS (
    SELECT DISTINCT
        "ParticipantBarcode" AS patient_id
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."MC3_MAF_V5_ONE_PER_TUMOR_SAMPLE"
    WHERE "Study" = 'BRCA'
      AND "Hugo_Symbol" = 'CDH1'
      AND "FILTER" = 'PASS'
)
SELECT
    cb."histological_type",
    COUNT(DISTINCT cb.patient_id)                                                   AS total_patients,
    COUNT(DISTINCT CASE WHEN cm.patient_id IS NOT NULL THEN cb.patient_id END)      AS mutated_patients,
    ROUND(
        (COUNT(DISTINCT CASE WHEN cm.patient_id IS NOT NULL THEN cb.patient_id END) * 100.0)
        / COUNT(DISTINCT cb.patient_id), 4
    )                                                                               AS mutation_percentage
FROM clinical_brca cb
LEFT JOIN cdh1_mut cm
       ON cb.patient_id = cm.patient_id
GROUP BY cb."histological_type"
ORDER BY mutation_percentage DESC
LIMIT 5;