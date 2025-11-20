-- 1) Find the drug (by drug_name) with the greatest total number of
--    Part-D prescription claims written in New York (NY) in 2014.
-- 2) For that drug, list the five U.S. states with the highest total
--    claim counts, along with their aggregated claim counts and costs.

WITH ny_drug_totals AS (
  SELECT
    drug_name,
    SUM(total_claim_count) AS ny_total_claims
  FROM `bigquery-public-data.cms_medicare.part_d_prescriber_2014`
  WHERE nppes_provider_state = 'NY'
  GROUP BY drug_name
),
top_ny_drug AS (          -- drug with most claims in NY
  SELECT
    drug_name
  FROM ny_drug_totals
  ORDER BY ny_total_claims DESC
  LIMIT 1
),
state_totals AS (         -- totals for that drug across all states
  SELECT
    nppes_provider_state AS state,
    SUM(total_claim_count) AS total_claims,
    SUM(total_drug_cost)  AS total_drug_cost
  FROM `bigquery-public-data.cms_medicare.part_d_prescriber_2014`
  WHERE drug_name IN (SELECT drug_name FROM top_ny_drug)
    AND nppes_provider_state IS NOT NULL
  GROUP BY state
)

SELECT
  state,
  total_claims,
  total_drug_cost
FROM state_totals
ORDER BY total_claims DESC
LIMIT 5;