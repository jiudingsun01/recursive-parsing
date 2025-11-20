WITH clinical_braca AS (
    SELECT
        LOWER(TRIM("histological_type"))                                   AS histological_type,
        "bcr_patient_barcode"                                              AS patient_id
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."CLINICAL_PANCAN_PATIENT_WITH_FOLLOWUP_FILTERED"
    WHERE
        "acronym" = 'BRCA'
        AND "histological_type" IS NOT NULL
),
cdh1_mutated_patients AS (
    SELECT DISTINCT
        "ParticipantBarcode" AS patient_id
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."MC3_MAF_V5_ONE_PER_TUMOR_SAMPLE"
    WHERE
        "Study" = 'BRCA'
        AND "Hugo_Symbol" = 'CDH1'
        AND "FILTER" = 'PASS'
)
SELECT
    histological_type                                            AS "HISTOLOGICAL_TYPE",
    COUNT(DISTINCT CASE WHEN m.patient_id IS NOT NULL THEN c.patient_id END)     AS "CDH1_MUTATED_PATIENTS",
    COUNT(DISTINCT c.patient_id)                                 AS "TOTAL_PATIENTS",
    ROUND(
        COUNT(DISTINCT CASE WHEN m.patient_id IS NOT NULL THEN c.patient_id END) 
        * 100.0 
        / NULLIF(COUNT(DISTINCT c.patient_id), 0), 4)            AS "PERCENT_MUTATED"
FROM clinical_braca c
LEFT JOIN cdh1_mutated_patients m
    ON c.patient_id = m.patient_id
GROUP BY histological_type
HAVING COUNT(DISTINCT c.patient_id) > 0
ORDER BY "PERCENT_MUTATED" DESC
LIMIT 5;