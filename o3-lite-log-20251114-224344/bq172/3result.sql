-- 1) Find the drug with the highest total number of prescriptions (claim counts)
--    in New York (NY) in 2014.
WITH ny_top_drug AS (
  SELECT
    drug_name,
    SUM(total_claim_count) AS ny_total_claims
  FROM
    `bigquery-public-data.cms_medicare.part_d_prescriber_2014`
  WHERE
    nppes_provider_state = 'NY'
    AND total_claim_count IS NOT NULL
  GROUP BY
    drug_name
  ORDER BY
    ny_total_claims DESC
  LIMIT 1
),

-- 2) For that drug, aggregate claim counts and drug costs by state.
state_totals AS (
  SELECT
    nppes_provider_state AS state,
    SUM(total_claim_count) AS total_claims,
    SUM(total_drug_cost)  AS total_drug_cost
  FROM
    `bigquery-public-data.cms_medicare.part_d_prescriber_2014`
  WHERE
    drug_name IN (SELECT drug_name FROM ny_top_drug)
    AND nppes_provider_state IS NOT NULL
  GROUP BY
    state
)

-- 3) Return the five states with the highest total claim counts.
SELECT
  state,
  total_claims,
  total_drug_cost
FROM
  state_totals
ORDER BY
  total_claims DESC
LIMIT 5;