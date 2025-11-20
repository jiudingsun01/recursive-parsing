WITH brca_clin AS (  -- BRCA patients with known histological type
    SELECT
        "bcr_patient_barcode"        AS "ParticipantBarcode",
        "histological_type"
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."CLINICAL_PANCAN_PATIENT_WITH_FOLLOWUP_FILTERED"
    WHERE "acronym" = 'BRCA'
      AND "histological_type" IS NOT NULL
      AND "histological_type" NOT IN ('[Not Available]', '[Not Applicable]', '[Unknown]', '', 'Unknown')
), 

cdh1_mut AS (        -- reliable CDH1 mutations (FILTER = 'PASS')
    SELECT DISTINCT
        "ParticipantBarcode"
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."MC3_MAF_V5_ONE_PER_TUMOR_SAMPLE"
    WHERE "Study" = 'BRCA'
      AND "Hugo_Symbol" = 'CDH1'
      AND "FILTER" = 'PASS'
),

patient_status AS (  -- assign mutation status per patient
    SELECT
        c."ParticipantBarcode",
        c."histological_type",
        CASE 
            WHEN m."ParticipantBarcode" IS NOT NULL THEN 'Mutated' 
            ELSE 'Wildtype' 
        END AS "mutation_status"
    FROM brca_clin c
    LEFT JOIN cdh1_mut m
           ON c."ParticipantBarcode" = m."ParticipantBarcode"
),

counts AS (          -- contingency table: observed counts
    SELECT
        "histological_type",
        "mutation_status",
        COUNT(*) AS "obs_count"
    FROM patient_status
    GROUP BY
        "histological_type",
        "mutation_status"
),

row_totals AS (
    SELECT
        "histological_type",
        SUM("obs_count") AS "row_total"
    FROM counts
    GROUP BY "histological_type"
),
col_totals AS (
    SELECT
        "mutation_status",
        SUM("obs_count") AS "col_total"
    FROM counts
    GROUP BY "mutation_status"
),
grand_total AS (
    SELECT SUM("obs_count") AS "gt" FROM counts
),

-- keep only rows/columns with marginal totals > 10
valid_rows AS (
    SELECT "histological_type" FROM row_totals WHERE "row_total" > 10
),
valid_cols AS (
    SELECT "mutation_status" FROM col_totals WHERE "col_total" > 10
),

filtered_counts AS (
    SELECT 
        c."histological_type",
        c."mutation_status",
        c."obs_count"
    FROM counts c
    JOIN valid_rows vr  ON c."histological_type"  = vr."histological_type"
    JOIN valid_cols vc  ON c."mutation_status"    = vc."mutation_status"
),

filtered_row_totals AS (
    SELECT
        "histological_type",
        SUM("obs_count") AS "row_total"
    FROM filtered_counts
    GROUP BY "histological_type"
),
filtered_col_totals AS (
    SELECT
        "mutation_status",
        SUM("obs_count") AS "col_total"
    FROM filtered_counts
    GROUP BY "mutation_status"
),
filtered_grand_total AS (
    SELECT SUM("obs_count") AS "gt" FROM filtered_counts
),

expected AS (        -- expected counts under independence
    SELECT
        fc."histological_type",
        fc."mutation_status",
        fc."obs_count",
        fr."row_total",
        fcl."col_total",
        fgt."gt"                                     AS "grand_total",
        (fr."row_total" * fcl."col_total") / fgt."gt" AS "exp_count"
    FROM filtered_counts        fc
    JOIN filtered_row_totals    fr  ON fc."histological_type" = fr."histological_type"
    JOIN filtered_col_totals    fcl ON fc."mutation_status"   = fcl."mutation_status"
    CROSS JOIN filtered_grand_total fgt
),

chi_square AS (      -- chi-square statistic
    SELECT 
        SUM( POWER(("obs_count" - "exp_count"), 2) / NULLIF("exp_count", 0) ) AS "chi_square_value"
    FROM expected
)

SELECT 
    "chi_square_value"
FROM chi_square;