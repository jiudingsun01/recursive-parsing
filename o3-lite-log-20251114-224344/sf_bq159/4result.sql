WITH clinical_brca AS (
    -- BRCA patients with known histological type
    SELECT
        "bcr_patient_barcode" AS PARTICIPANTBARCODE,
        "histological_type"   AS HISTO_TYPE
    FROM
        PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."CLINICAL_PANCAN_PATIENT_WITH_FOLLOWUP_FILTERED"
    WHERE
        "acronym" = 'BRCA'
        AND "histological_type" IS NOT NULL
),
cdh1_mutated AS (
    -- BRCA patients carrying reliable (PASS) CDH1 mutations
    SELECT DISTINCT
        "ParticipantBarcode" AS PARTICIPANTBARCODE
    FROM
        PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."MC3_MAF_V5_ONE_PER_TUMOR_SAMPLE"
    WHERE
        "Study" = 'BRCA'
        AND "Hugo_Symbol" = 'CDH1'
        AND "FILTER" = 'PASS'
),
patient_status AS (
    -- Assign mutation status per patient
    SELECT
        c.PARTICIPANTBARCODE,
        c.HISTO_TYPE,
        CASE
            WHEN m.PARTICIPANTBARCODE IS NOT NULL THEN 'Mutated'
            ELSE 'Not_Mutated'
        END AS MUT_STATUS
    FROM clinical_brca c
    LEFT JOIN cdh1_mutated m
        ON c.PARTICIPANTBARCODE = m.PARTICIPANTBARCODE
),
contingency AS (
    -- Observed counts
    SELECT
        HISTO_TYPE,
        MUT_STATUS,
        COUNT(*) AS OBS
    FROM patient_status
    GROUP BY
        HISTO_TYPE,
        MUT_STATUS
),
row_totals AS (
    SELECT
        HISTO_TYPE,
        SUM(OBS) AS ROW_TOTAL
    FROM contingency
    GROUP BY HISTO_TYPE
),
col_totals AS (
    SELECT
        MUT_STATUS,
        SUM(OBS) AS COL_TOTAL
    FROM contingency
    GROUP BY MUT_STATUS
),
valid_contingency AS (
    -- Keep only cells where both row & column totals exceed 10
    SELECT
        c.*
    FROM
        contingency        c
        JOIN row_totals    r ON c.HISTO_TYPE = r.HISTO_TYPE
        JOIN col_totals    k ON c.MUT_STATUS = k.MUT_STATUS
    WHERE
        r.ROW_TOTAL > 10
        AND k.COL_TOTAL > 10
),
row_totals_v AS (
    SELECT
        HISTO_TYPE,
        SUM(OBS) AS ROW_TOTAL
    FROM valid_contingency
    GROUP BY HISTO_TYPE
),
col_totals_v AS (
    SELECT
        MUT_STATUS,
        SUM(OBS) AS COL_TOTAL
    FROM valid_contingency
    GROUP BY MUT_STATUS
),
grand_total_v AS (
    SELECT SUM(OBS) AS GRAND_TOTAL
    FROM valid_contingency
),
expected AS (
    -- Expected counts for each cell
    SELECT
        v.HISTO_TYPE,
        v.MUT_STATUS,
        v.OBS,
        (r.ROW_TOTAL * k.COL_TOTAL) / (g.GRAND_TOTAL :: FLOAT) AS EXP_CNT
    FROM
        valid_contingency v
        JOIN row_totals_v r ON v.HISTO_TYPE   = r.HISTO_TYPE
        JOIN col_totals_v k ON v.MUT_STATUS   = k.MUT_STATUS
        CROSS JOIN grand_total_v g
),
chi_components AS (
    -- Summation of (O-E)^2 / E
    SELECT
        SUM( POWER(OBS - EXP_CNT, 2) / EXP_CNT ) AS CHI_SQUARE_VALUE
    FROM expected
)
SELECT
    CHI_SQUARE_VALUE
FROM chi_components;