WITH ny_drug_totals AS (
  -- 1.  Aggregate total prescriptions by drug within New York State
  SELECT
    drug_name,
    SUM(total_claim_count) AS total_claims
  FROM
    `bigquery-public-data.cms_medicare.part_d_prescriber_2014`
  WHERE
    nppes_provider_state = 'NY'
  GROUP BY
    drug_name
),
top_ny_drug AS (
  -- 2.  Identify the single drug with the highest number of NY prescriptions
  SELECT
    drug_name
  FROM
    ny_drug_totals
  ORDER BY
    total_claims DESC
  LIMIT 1
),
state_totals AS (
  -- 3.  For that drug, compute totals by state
  SELECT
    nppes_provider_state AS state,
    SUM(total_claim_count) AS total_claims,
    SUM(total_drug_cost)  AS total_drug_cost
  FROM
    `bigquery-public-data.cms_medicare.part_d_prescriber_2014`
  WHERE
    drug_name = (SELECT drug_name FROM top_ny_drug)
  GROUP BY
    state
)
-- 4.  Return the five states with the highest claim counts
SELECT
  state,
  total_claims,
  total_drug_cost
FROM
  state_totals
WHERE
  state IS NOT NULL
ORDER BY
  total_claims DESC
LIMIT 5;