WITH clinical_brca AS (   -- BRCA patients with known histological type
    SELECT
        "bcr_patient_barcode"      AS participant,
        "histological_type"
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."CLINICAL_PANCAN_PATIENT_WITH_FOLLOWUP_FILTERED"
    WHERE "acronym" = 'BRCA'
      AND "histological_type" IS NOT NULL
      AND "histological_type" NOT IN ('[Not Available]','[Discrepancy]','[Unknown]','[Not Applicable]')
), cdh1_mut AS (          -- reliable CDH1 mutations (FILTER = 'PASS')
    SELECT DISTINCT
        "ParticipantBarcode" AS participant
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."MC3_MAF_V5_ONE_PER_TUMOR_SAMPLE"
    WHERE "Study" = 'BRCA'
      AND "Hugo_Symbol" = 'CDH1'
      AND "FILTER" = 'PASS'
), patient_status AS (    -- assign mutation status per patient
    SELECT
        c.participant,
        c."histological_type",
        CASE WHEN m.participant IS NOT NULL THEN 'Mutated' ELSE 'Wildtype' END AS mutation_status
    FROM clinical_brca c
    LEFT JOIN cdh1_mut m
        ON c.participant = m.participant
), row_totals AS (        -- totals per histological type
    SELECT
        "histological_type",
        COUNT(*) AS row_total
    FROM patient_status
    GROUP BY "histological_type"
), col_totals AS (        -- totals per mutation status
    SELECT
        mutation_status,
        COUNT(*) AS col_total
    FROM patient_status
    GROUP BY mutation_status
), filtered AS (          -- keep categories with marginal totals > 10
    SELECT p.*
    FROM patient_status p
    JOIN row_totals r
      ON p."histological_type" = r."histological_type"
    JOIN col_totals c
      ON p.mutation_status = c.mutation_status
    WHERE r.row_total > 10
      AND c.col_total > 10
), observed AS (          -- contingency table counts
    SELECT
        "histological_type",
        mutation_status,
        COUNT(*) AS observed
    FROM filtered
    GROUP BY
        "histological_type",
        mutation_status
), totals AS (            -- add marginal and grand totals
    SELECT
        o.*,
        SUM(observed) OVER (PARTITION BY "histological_type")         AS row_total,
        SUM(observed) OVER (PARTITION BY mutation_status)             AS col_total,
        SUM(observed) OVER ()                                         AS grand_total
    FROM observed o
), chi_calc AS (          -- chi-square statistic
    SELECT
        SUM( POWER(observed - (row_total * col_total / grand_total), 2)
             / (row_total * col_total / grand_total) ) AS chi_square
    FROM totals
)
SELECT chi_square
FROM chi_calc;