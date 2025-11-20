WITH state_drug_totals AS (
  -- Aggregate total claims for each (state, drug) pair
  SELECT
    `nppes_provider_state`      AS state,
    `drug_name`                 AS medication,
    SUM(`total_claim_count`)    AS total_claims
  FROM
    `bigquery-public-data.cms_medicare.part_d_prescriber_2014`
  WHERE
    `nppes_provider_state` IS NOT NULL          -- exclude rows without a state
    AND `drug_name` IS NOT NULL                 -- exclude rows without a drug name
  GROUP BY
    state, medication
),
ranked AS (
  -- Rank drugs within each state by total claims
  SELECT
    state,
    medication,
    total_claims,
    ROW_NUMBER() OVER (
      PARTITION BY state
      ORDER BY total_claims DESC
    ) AS rn
  FROM
    state_drug_totals
)
-- Return the top-ranked (most prescribed) drug for each state
SELECT
  state,
  medication AS most_prescribed_medication,
  total_claims
FROM
  ranked
WHERE
  rn = 1
ORDER BY
  state;