-- Most prescribed medication in each U.S. state for calendar year 2014
WITH state_drug_totals AS (
  SELECT
    `nppes_provider_state`       AS state,
    UPPER(`drug_name`)           AS drug_name,          -- normalize case
    SUM(`total_claim_count`)     AS total_prescriptions
  FROM
    `bigquery-public-data.cms_medicare.part_d_prescriber_2014`
  WHERE
    nppes_provider_state IS NOT NULL
    AND drug_name IS NOT NULL
  GROUP BY
    state,
    drug_name
),
ranked_drugs AS (
  SELECT
    state,
    drug_name,
    total_prescriptions,
    ROW_NUMBER() OVER (PARTITION BY state
                       ORDER BY total_prescriptions DESC, drug_name) AS rn
  FROM
    state_drug_totals
)
SELECT
  state,
  drug_name          AS most_prescribed_drug,
  total_prescriptions
FROM
  ranked_drugs
WHERE
  rn = 1
ORDER BY
  state;