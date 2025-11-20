/*-----------------------------------------------------------
  Chi-square test for association between histological type
  and CDH1-mutation status in BRCA (PanCancer Atlas).

  Steps
  1) Select BRCA patients with known (non-NULL / non-blank /
     non-[Not Available]) histological type from clinical data.
  2) Identify BRCA participants carrying at least one reliable
     (FILTER='PASS') CDH1 mutation in MC3 MAF table.
  3) Create a two-level mutation-status flag (Mutated / Wild_Type).
  4) Build contingency table (histological_type × mutation_status).
  5) Exclude rows/columns whose marginal totals ≤ 10.
  6) Compute expected counts and χ² statistic:
        χ² = Σ ( (Observed-Expected)² / Expected )
-----------------------------------------------------------*/
WITH clinical_brca AS (
    SELECT
        "patient_id"              AS "ParticipantBarcode",
        TRIM("histological_type") AS "hist_type"
    FROM
        PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."CLINICAL_PANCAN_PATIENT_WITH_FOLLOWUP_FILTERED"
    WHERE
        "acronym" = 'BRCA'
        AND "histological_type" IS NOT NULL
        AND TRIM("histological_type") NOT IN ('', '[Not Available]', '[Unknown]')
),
cdh1_mutated AS (
    SELECT DISTINCT
        "ParticipantBarcode"
    FROM
        PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."MC3_MAF_V5_ONE_PER_TUMOR_SAMPLE"
    WHERE
        "Study" = 'BRCA'
        AND "Hugo_Symbol" = 'CDH1'
        AND UPPER("FILTER") = 'PASS'
),
combined AS (
    SELECT
        c."ParticipantBarcode",
        c."hist_type",
        CASE
            WHEN m."ParticipantBarcode" IS NOT NULL THEN 'Mutated'
            ELSE 'Wild_Type'
        END AS "mutation_status"
    FROM
        clinical_brca c
        LEFT JOIN cdh1_mutated m
            ON c."ParticipantBarcode" = m."ParticipantBarcode"
),
contingency AS (
    SELECT
        "hist_type",
        "mutation_status",
        COUNT(*) AS "obs_cnt"
    FROM
        combined
    GROUP BY
        "hist_type",
        "mutation_status"
),
row_totals AS (
    SELECT
        "hist_type",
        SUM("obs_cnt") AS "row_total"
    FROM
        contingency
    GROUP BY
        "hist_type"
),
col_totals AS (
    SELECT
        "mutation_status",
        SUM("obs_cnt") AS "col_total"
    FROM
        contingency
    GROUP BY
        "mutation_status"
),
grand_tot AS (
    SELECT SUM("obs_cnt") AS "N" FROM contingency
),
-- keep only categories (rows/cols) with marginal totals > 10
filtered AS (
    SELECT
        c."hist_type",
        c."mutation_status",
        c."obs_cnt",
        r."row_total",
        col."col_total",
        g."N"
    FROM
        contingency c
        JOIN row_totals r
            ON c."hist_type" = r."hist_type"
        JOIN col_totals col
            ON c."mutation_status" = col."mutation_status"
        CROSS JOIN grand_tot g
    WHERE
        r."row_total"  > 10
        AND col."col_total" > 10
),
expected AS (
    SELECT
        *,
        (r."row_total" * col."col_total") / g."N" AS "exp_cnt"
    FROM
        filtered f
        JOIN row_totals r
            ON f."hist_type" = r."hist_type"
        JOIN col_totals col
            ON f."mutation_status" = col."mutation_status"
        JOIN grand_tot g
),
chi_calc AS (
    SELECT
        SUM( POWER( ("obs_cnt" - "exp_cnt"), 2 ) / "exp_cnt" ) AS "chi_square_value"
    FROM
        expected
)
SELECT
    "chi_square_value"
FROM
    chi_calc;