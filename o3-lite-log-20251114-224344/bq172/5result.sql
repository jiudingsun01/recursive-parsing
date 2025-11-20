-- 1) Find the drug that had the highest total number of prescriptions (claim counts)
--    in New York (NY) during 2014.
-- 2) For that drug, compute each state’s total claim counts and total drug costs.
-- 3) Return the five states with the largest claim counts.

WITH ny_drug_totals AS (
  SELECT
    drug_name,
    SUM(total_claim_count) AS ny_total_claims
  FROM `bigquery-public-data.cms_medicare.part_d_prescriber_2014`
  WHERE nppes_provider_state = 'NY'
  GROUP BY drug_name
),
top_ny_drug AS (
  SELECT
    drug_name
  FROM ny_drug_totals
  ORDER BY ny_total_claims DESC
  LIMIT 1                     -- the single most-prescribed drug in NY
),
state_totals_for_top_drug AS (
  SELECT
    nppes_provider_state AS state,
    SUM(total_claim_count)   AS total_claims,
    SUM(total_drug_cost)     AS total_drug_cost
  FROM `bigquery-public-data.cms_medicare.part_d_prescriber_2014`
  WHERE drug_name IN (SELECT drug_name FROM top_ny_drug)
    AND nppes_provider_state IS NOT NULL
  GROUP BY nppes_provider_state
)
SELECT
  state,
  total_claims,
  total_drug_cost
FROM state_totals_for_top_drug
ORDER BY total_claims DESC
LIMIT 5;