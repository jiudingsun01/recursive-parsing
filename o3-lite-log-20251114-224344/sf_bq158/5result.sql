WITH brca_patients AS (
    SELECT
        "bcr_patient_barcode"    AS patient_id,
        "histological_type"
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."CLINICAL_PANCAN_PATIENT_WITH_FOLLOWUP_FILTERED"
    WHERE "acronym" = 'BRCA'
      AND "histological_type" IS NOT NULL
), 

cdh1_mutated_patients AS (
    SELECT DISTINCT
        "ParticipantBarcode" AS patient_id
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."MC3_MAF_V5_ONE_PER_TUMOR_SAMPLE"
    WHERE "Study" = 'BRCA'
      AND "Hugo_Symbol" = 'CDH1'
)

SELECT
    bp."histological_type",
    ROUND(AVG(CASE WHEN mp.patient_id IS NOT NULL THEN 1 ELSE 0 END) * 100, 4) AS "mutation_percentage"
FROM brca_patients bp
LEFT JOIN cdh1_mutated_patients mp
  ON bp.patient_id = mp.patient_id
GROUP BY bp."histological_type"
ORDER BY "mutation_percentage" DESC
LIMIT 5;