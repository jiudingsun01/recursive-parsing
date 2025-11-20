-- 1) Identify the drug with the highest total number of prescriptions (total_claim_count)
--    written in New York (NY) during 2014.
-- 2) For that drug, aggregate total claim counts and total drug costs for every state.
-- 3) Return the five states with the largest total claim counts for this drug.

WITH ny_drug_totals AS (
  SELECT
    UPPER(TRIM(drug_name)) AS drug_name,
    SUM(total_claim_count) AS ny_total_claims
  FROM `bigquery-public-data.cms_medicare.part_d_prescriber_2014`
  WHERE nppes_provider_state = 'NY'
  GROUP BY drug_name
),
top_drug AS (
  SELECT
    drug_name
  FROM ny_drug_totals
  ORDER BY ny_total_claims DESC
  LIMIT 1
),
state_totals AS (
  SELECT
    nppes_provider_state AS state,
    SUM(total_claim_count) AS total_claims,
    SUM(total_drug_cost) AS total_drug_cost
  FROM `bigquery-public-data.cms_medicare.part_d_prescriber_2014`
  WHERE UPPER(TRIM(drug_name)) IN (SELECT drug_name FROM top_drug)
    AND nppes_provider_state IS NOT NULL
  GROUP BY nppes_provider_state
)
SELECT
  state,
  total_claims,
  total_drug_cost
FROM state_totals
ORDER BY total_claims DESC
LIMIT 5;