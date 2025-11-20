WITH
-- 1.  BRCA patients with a known histological type
brca_clinical AS (
  SELECT
    "bcr_patient_barcode"        AS participant_barcode,
    "histological_type"
  FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."CLINICAL_PANCAN_PATIENT_WITH_FOLLOWUP_FILTERED"
  WHERE
        "acronym" = 'BRCA'
    AND "histological_type" IS NOT NULL
),

-- 2.  Participants having at least one reliable (FILTER='PASS') CDH1 mutation
cdh1_mutated AS (
  SELECT DISTINCT
         "ParticipantBarcode" AS participant_barcode
  FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."MC3_MAF_V5_ONE_PER_TUMOR_SAMPLE"
  WHERE
        "Study"        = 'BRCA'
    AND "Hugo_Symbol"  = 'CDH1'
    AND "FILTER"       = 'PASS'
),

-- 3.  Combine clinical data with mutation status
combined AS (
  SELECT
      c.participant_barcode,
      c."histological_type",
      CASE WHEN m.participant_barcode IS NULL THEN 0 ELSE 1 END AS mutated_status   -- 0 = no CDH1 mutation, 1 = CDH1 mutated
  FROM brca_clinical c
  LEFT JOIN cdh1_mutated m
    ON c.participant_barcode = m.participant_barcode
),

-- 4.  Exclude histological types with total count ≤ 10
filtered_hist AS (
  SELECT *
  FROM (
        SELECT
            *,
            COUNT(*) OVER (PARTITION BY "histological_type") AS hist_total
        FROM combined
       )
  WHERE hist_total > 10
),

-- 5.  Build contingency table (observed counts)
contingency AS (
  SELECT
      "histological_type",
      mutated_status,
      COUNT(*) AS observed
  FROM filtered_hist
  GROUP BY
      "histological_type",
      mutated_status
),

-- 6.  Compute marginal (row & column) totals and grand total
row_totals AS (
  SELECT
      "histological_type",
      SUM(observed) AS row_total
  FROM contingency
  GROUP BY "histological_type"
),
col_totals AS (
  SELECT
      mutated_status,
      SUM(observed) AS col_total
  FROM contingency
  GROUP BY mutated_status
  HAVING SUM(observed) > 10                       -- keep mutation-status levels with total > 10
),
grand_total AS (
  SELECT SUM(observed) AS grand_total
  FROM contingency
  WHERE mutated_status IN (SELECT mutated_status FROM col_totals)  -- ensure consistency with column filtering
),

-- 7.  Keep only rows whose mutation-status levels passed the ≥10 rule
contingency_filtered AS (
  SELECT c.*
  FROM contingency c
  JOIN col_totals ct
    ON c.mutated_status = ct.mutated_status
),

-- 8.  Recompute row totals after column filtering (may remove some rows)
row_totals_final AS (
  SELECT
      "histological_type",
      SUM(observed) AS row_total
  FROM contingency_filtered
  GROUP BY "histological_type"
  HAVING SUM(observed) > 10                       -- enforce ≥10 per histological type
),

-- 9.  Expected counts and chi-square contributions
expected AS (
  SELECT
      cf."histological_type",
      cf.mutated_status,
      cf.observed,
      (rt.row_total * ct.col_total) / gt.grand_total AS expected_count,
      POWER(cf.observed - (rt.row_total * ct.col_total) / gt.grand_total, 2)
        / NULLIF((rt.row_total * ct.col_total) / gt.grand_total, 0)                 AS chi_component
  FROM contingency_filtered  cf
  JOIN row_totals_final rt   ON cf."histological_type" = rt."histological_type"
  JOIN col_totals      ct    ON cf.mutated_status      = ct.mutated_status
  CROSS JOIN grand_total gt
),

-- 10.  Final chi-square statistic
chi_square_result AS (
  SELECT
      ROUND(SUM(chi_component), 4) AS chi_square_value
  FROM expected
)

SELECT * FROM chi_square_result;