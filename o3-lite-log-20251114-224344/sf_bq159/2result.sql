WITH brca_clinical AS (  -- BRCA patients with known histological type
    SELECT
        "bcr_patient_barcode"        AS "ParticipantBarcode",
        "histological_type"          AS "hist_type"
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."CLINICAL_PANCAN_PATIENT_WITH_FOLLOWUP_FILTERED"
    WHERE "acronym" = 'BRCA'
      AND "histological_type" IS NOT NULL
),
cdh1_mutated AS (         -- patients carrying at least one reliable CDH1 mutation
    SELECT DISTINCT
        "ParticipantBarcode"
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."MC3_MAF_V5_ONE_PER_TUMOR_SAMPLE"
    WHERE "Study" = 'BRCA'
      AND "Hugo_Symbol" = 'CDH1'
      AND "FILTER" = 'PASS'
),
patient_status AS (       -- combine clinical info with mutation status
    SELECT
        c."ParticipantBarcode",
        c."hist_type",
        CASE WHEN m."ParticipantBarcode" IS NOT NULL THEN 'Mutated' ELSE 'WildType' END AS "mutation_status"
    FROM brca_clinical c
    LEFT JOIN cdh1_mutated m
           ON c."ParticipantBarcode" = m."ParticipantBarcode"
),
obs_counts AS (           -- observed counts per histology × mutation status
    SELECT
        "hist_type",
        "mutation_status",
        COUNT(*) AS "obs"
    FROM patient_status
    GROUP BY
        "hist_type",
        "mutation_status"
),
row_totals AS (
    SELECT "hist_type", SUM("obs") AS "row_total"
    FROM obs_counts
    GROUP BY "hist_type"
),
col_totals AS (
    SELECT "mutation_status", SUM("obs") AS "col_total"
    FROM obs_counts
    GROUP BY "mutation_status"
),
grand_total AS (
    SELECT SUM("obs") AS "grand_total"
    FROM obs_counts
),
-- keep only histological types (rows) and mutation status (columns) with totals > 10
filtered_counts AS (
    SELECT oc.*
    FROM obs_counts oc
    JOIN row_totals rt  ON oc."hist_type" = rt."hist_type"        AND rt."row_total"    > 10
    JOIN col_totals ct ON oc."mutation_status" = ct."mutation_status" AND ct."col_total" > 10
),
row_totals_f AS (
    SELECT "hist_type", SUM("obs") AS "row_total"
    FROM filtered_counts
    GROUP BY "hist_type"
),
col_totals_f AS (
    SELECT "mutation_status", SUM("obs") AS "col_total"
    FROM filtered_counts
    GROUP BY "mutation_status"
),
grand_total_f AS (
    SELECT SUM("obs") AS "grand_total"
    FROM filtered_counts
),
expected AS (             -- expected counts under independence
    SELECT
        fc."hist_type",
        fc."mutation_status",
        fc."obs",
        (rt."row_total" * ct."col_total") / CAST(gt."grand_total" AS FLOAT) AS "expected"
    FROM filtered_counts     fc
    JOIN row_totals_f        rt ON rt."hist_type"        = fc."hist_type"
    JOIN col_totals_f        ct ON ct."mutation_status"  = fc."mutation_status"
    CROSS JOIN grand_total_f gt
)
SELECT
    ROUND(SUM(POWER("obs" - "expected", 2) / "expected"), 4) AS "chi_square_value"
FROM expected;