WITH brca_clin AS (
    SELECT 
        "bcr_patient_barcode"        AS patient_barcode,
        "histological_type"
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."CLINICAL_PANCAN_PATIENT_WITH_FOLLOWUP_FILTERED"
    WHERE "acronym" = 'BRCA'
      AND "histological_type" IS NOT NULL
),
cdh1_patients AS (
    SELECT DISTINCT 
        "ParticipantBarcode" AS patient_barcode
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."MC3_MAF_V5_ONE_PER_TUMOR_SAMPLE"
    WHERE "Study" = 'BRCA'
      AND "Hugo_Symbol" = 'CDH1'
)
SELECT
    bc."histological_type",
    COUNT(*)                                                   AS total_patients,
    SUM(CASE WHEN cp.patient_barcode IS NOT NULL THEN 1 ELSE 0 END) AS patients_with_cdh1_mut,
    ROUND(
        SUM(CASE WHEN cp.patient_barcode IS NOT NULL THEN 1 ELSE 0 END) * 100.0 
        / COUNT(*), 
        4
    )                                                          AS cdh1_mutation_percentage
FROM brca_clin bc
LEFT JOIN cdh1_patients cp
       ON bc.patient_barcode = cp.patient_barcode
GROUP BY bc."histological_type"
ORDER BY cdh1_mutation_percentage DESC
LIMIT 5;