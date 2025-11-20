WITH top_drug AS (
  -- Drug with the highest number of prescriptions in NY (2014)
  SELECT
    drug_name
  FROM `bigquery-public-data.cms_medicare.part_d_prescriber_2014`
  WHERE nppes_provider_state = 'NY'
  GROUP BY drug_name
  ORDER BY SUM(total_claim_count) DESC
  LIMIT 1
),

state_totals AS (
  -- Aggregate totals for that drug across all states
  SELECT
    p.nppes_provider_state AS state,
    SUM(p.total_claim_count) AS total_claims,
    SUM(p.total_drug_cost)   AS total_drug_cost
  FROM `bigquery-public-data.cms_medicare.part_d_prescriber_2014` AS p
  JOIN top_drug AS t
    ON p.drug_name = t.drug_name
  GROUP BY state
)

SELECT
  state,
  total_claims,
  total_drug_cost
FROM state_totals
ORDER BY total_claims DESC
LIMIT 5;