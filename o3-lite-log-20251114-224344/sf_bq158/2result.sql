WITH clinical_brca AS (
    SELECT 
        "bcr_patient_barcode"     AS participant,
        "histological_type"
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED.CLINICAL_PANCAN_PATIENT_WITH_FOLLOWUP_FILTERED
    WHERE 
        "acronym" = 'BRCA'
        AND "histological_type" IS NOT NULL
),
cdh1_mutated AS (
    SELECT DISTINCT
        "ParticipantBarcode" AS participant
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED.MC3_MAF_V5_ONE_PER_TUMOR_SAMPLE
    WHERE 
        "Study" = 'BRCA'
        AND "Hugo_Symbol" = 'CDH1'
)
SELECT
    c."histological_type",
    COUNT(CASE WHEN m.participant IS NOT NULL THEN 1 END)                         AS mutated_case_count,
    COUNT(*)                                                                      AS total_case_count,
    ROUND(100.0 * COUNT(CASE WHEN m.participant IS NOT NULL THEN 1 END) 
          / COUNT(*), 4)                                                          AS mutation_percentage
FROM clinical_brca c
LEFT JOIN cdh1_mutated m
       ON c.participant = m.participant
GROUP BY c."histological_type"
ORDER BY mutation_percentage DESC
LIMIT 5;