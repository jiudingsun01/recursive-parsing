WITH clinical_brca AS (
    -- Breast cancer patients with defined histological type
    SELECT
        "bcr_patient_barcode"      AS patient_barcode,
        "histological_type"
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."CLINICAL_PANCAN_PATIENT_WITH_FOLLOWUP_FILTERED"
    WHERE "acronym" = 'BRCA'
      AND "histological_type" IS NOT NULL
),

total_per_histology AS (
    -- Total number of BRCA patients in each histological type
    SELECT
        "histological_type",
        COUNT(DISTINCT patient_barcode) AS total_patients
    FROM clinical_brca
    GROUP BY "histological_type"
),

mutated_per_histology AS (
    -- Number of patients per histological type with at least one CDH1 mutation
    SELECT
        cb."histological_type",
        COUNT(DISTINCT m."ParticipantBarcode") AS mutated_patients
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."MC3_MAF_V5_ONE_PER_TUMOR_SAMPLE" m
    JOIN clinical_brca cb
          ON m."ParticipantBarcode" = cb.patient_barcode
    WHERE m."Study" = 'BRCA'
      AND UPPER(m."Hugo_Symbol") = 'CDH1'
      AND (m."FILTER" = 'PASS' OR m."FILTER" IS NULL)
    GROUP BY cb."histological_type"
),

combined AS (
    -- Combine totals with mutation counts and compute percentage
    SELECT
        t."histological_type",
        t.total_patients,
        COALESCE(m.mutated_patients, 0) AS mutated_patients,
        (COALESCE(m.mutated_patients, 0) * 100.0) / t.total_patients AS mutation_percentage
    FROM total_per_histology t
    LEFT JOIN mutated_per_histology m
           ON t."histological_type" = m."histological_type"
)

-- Top five histological types with highest CDH1 mutation percentage
SELECT
    "histological_type",
    total_patients,
    mutated_patients,
    ROUND(mutation_percentage, 4) AS mutation_percentage
FROM combined
ORDER BY mutation_percentage DESC
LIMIT 5;