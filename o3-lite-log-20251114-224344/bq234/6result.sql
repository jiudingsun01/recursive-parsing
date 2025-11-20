-- Most prescribed medication (by total claim count) in each U.S. state for 2014
WITH state_drug_totals AS (
  SELECT
    nppes_provider_state AS state,
    UPPER(drug_name)      AS drug_name,
    SUM(total_claim_count) AS total_claims
  FROM `bigquery-public-data.cms_medicare.part_d_prescriber_2014`
  WHERE nppes_provider_state IS NOT NULL
    AND nppes_provider_state <> ''
    AND drug_name IS NOT NULL
  GROUP BY state, drug_name
),
ranked_drugs AS (
  SELECT
    state,
    drug_name,
    total_claims,
    RANK() OVER (PARTITION BY state ORDER BY total_claims DESC, drug_name) AS rnk
  FROM state_drug_totals
)
SELECT
  state,
  drug_name AS most_prescribed_medication,
  total_claims
FROM ranked_drugs
WHERE rnk = 1
ORDER BY state;