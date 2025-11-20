WITH clinical_braca AS (    -- BRCA patients with known histology
    SELECT 
        "bcr_patient_barcode"  AS patient_barcode,
        "histological_type"
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."CLINICAL_PANCAN_PATIENT_WITH_FOLLOWUP_FILTERED"
    WHERE 
        "acronym" = 'BRCA' 
        AND "histological_type" IS NOT NULL
), 
cdh1_mutated_patients AS (  -- reliable CDH1 mutations (PASS only)
    SELECT DISTINCT 
        "ParticipantBarcode" AS patient_barcode
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."MC3_MAF_V5_ONE_PER_TUMOR_SAMPLE"
    WHERE 
        "Study" = 'BRCA'
        AND "Hugo_Symbol" = 'CDH1'
        AND "FILTER" = 'PASS'
), 
clinical_mutation_status AS (   -- add mutation status per patient
    SELECT 
        c.patient_barcode,
        c."histological_type",
        CASE 
            WHEN m.patient_barcode IS NOT NULL THEN 'Mutated' 
            ELSE 'Not Mutated' 
        END AS mutation_status
    FROM clinical_braca c
    LEFT JOIN cdh1_mutated_patients m
        ON c.patient_barcode = m.patient_barcode
), 
observed_counts AS (            -- contingency table
    SELECT 
        "histological_type",
        mutation_status,
        COUNT(*) AS observed
    FROM clinical_mutation_status
    GROUP BY 
        "histological_type",
        mutation_status
), 
row_totals AS (                 -- totals per histology
    SELECT 
        "histological_type",
        SUM(observed) AS row_total
    FROM observed_counts
    GROUP BY "histological_type"
), 
col_totals AS (                 -- totals per mutation status
    SELECT 
        mutation_status,
        SUM(observed) AS col_total
    FROM observed_counts
    GROUP BY mutation_status
), 
grand_total AS (                -- overall total
    SELECT SUM(observed) AS grand_tot FROM observed_counts
), 
-- keep only categories with adequate marginal totals (>10)
filtered_counts AS (
    SELECT 
        o."histological_type",
        o.mutation_status,
        o.observed
    FROM observed_counts o
    JOIN row_totals r ON r."histological_type" = o."histological_type"
    JOIN col_totals c ON c.mutation_status       = o.mutation_status
    WHERE r.row_total > 10 
      AND c.col_total > 10
), 
row_totals_f AS (
    SELECT 
        "histological_type",
        SUM(observed) AS row_total
    FROM filtered_counts
    GROUP BY "histological_type"
), 
col_totals_f AS (
    SELECT 
        mutation_status,
        SUM(observed) AS col_total
    FROM filtered_counts
    GROUP BY mutation_status
), 
grand_total_f AS (
    SELECT SUM(observed) AS grand_tot FROM filtered_counts
), 
chi_square_calc AS (            -- χ² = Σ (O-E)² / E
    SELECT 
        SUM( POWER(f.observed - (rt.row_total * ct.col_total / gt.grand_tot), 2) 
              / (rt.row_total * ct.col_total / gt.grand_tot) ) AS chi_square_value
    FROM filtered_counts          f
    JOIN row_totals_f             rt ON rt."histological_type" = f."histological_type"
    JOIN col_totals_f             ct ON ct.mutation_status     = f.mutation_status
    CROSS JOIN grand_total_f      gt
)
SELECT 
    ROUND(chi_square_value, 4) AS "chi_square_value"
FROM chi_square_calc;