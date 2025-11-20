WITH brca_patients AS (
    -- All BRCA participants with their histological type
    SELECT 
        "bcr_patient_barcode"           AS patient_barcode,
        "histological_type"
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."CLINICAL_PANCAN_PATIENT_WITH_FOLLOWUP_FILTERED"
    WHERE "acronym" = 'BRCA'
),
cdh1_mutated AS (
    -- BRCA participants carrying a PASS-filtered CDH1 mutation
    SELECT DISTINCT 
        "ParticipantBarcode" AS patient_barcode
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."MC3_MAF_V5_ONE_PER_TUMOR_SAMPLE"
    WHERE 
        "Study"        = 'BRCA'
        AND "Hugo_Symbol" = 'CDH1'
        AND "FILTER"      = 'PASS'
)
SELECT
    bp."histological_type",
    ROUND(
        SUM(CASE WHEN cm.patient_barcode IS NOT NULL THEN 1 ELSE 0 END) 
        * 100.0 / COUNT(*), 4
    ) AS mutation_percentage
FROM brca_patients bp
LEFT JOIN cdh1_mutated cm
       ON bp.patient_barcode = cm.patient_barcode
WHERE bp."histological_type" IS NOT NULL
GROUP BY bp."histological_type"
ORDER BY mutation_percentage DESC
LIMIT 5;