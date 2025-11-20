WITH state_drug_totals AS (
  /* 1.  Aggregate total prescription claims per drug in each state */
  SELECT
    nppes_provider_state           AS state,
    UPPER(TRIM(drug_name))         AS drug_name,
    SUM(CAST(total_claim_count AS INT64)) AS total_claims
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
  /* 2.  Rank drugs within each state by total claims (largest first) */
  SELECT
    state,
    drug_name,
    total_claims,
    ROW_NUMBER() OVER (
      PARTITION BY state
      ORDER BY total_claims DESC,              -- highest number of claims
               drug_name                       -- tie-breaker: alphabetical
    ) AS rn
  FROM
    state_drug_totals
)
-- 3.  Pick the top-ranked (most prescribed) drug for every state
SELECT
  state,
  drug_name AS most_prescribed_medication,
  total_claims
FROM
  ranked_drugs
WHERE
  rn = 1
ORDER BY
  state;