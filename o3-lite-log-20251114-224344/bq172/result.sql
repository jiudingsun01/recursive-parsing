-- 1) Identify the drug with the highest total number of prescriptions (claim counts)
--    written in New York (NY) in 2014.
-- 2) For that drug, aggregate total claim counts and total drug costs by state.
-- 3) Return the five states with the largest claim counts.

WITH ny_top_drug AS (
  SELECT
    drug_name,
    SUM(total_claim_count) AS total_claims_ny
  FROM
    `bigquery-public-data.cms_medicare.part_d_prescriber_2014`
  WHERE
    nppes_provider_state = 'NY'
  GROUP BY
    drug_name
  ORDER BY
    total_claims_ny DESC
  LIMIT 1
)

SELECT
  t.nppes_provider_state AS state,
  SUM(t.total_claim_count) AS total_claims,
  SUM(t.total_drug_cost) AS total_drug_cost
FROM
  `bigquery-public-data.cms_medicare.part_d_prescriber_2014` AS t
JOIN
  ny_top_drug d
ON
  t.drug_name = d.drug_name            -- focus on the single top NY drug
GROUP BY
  state
ORDER BY
  total_claims DESC
LIMIT 5;