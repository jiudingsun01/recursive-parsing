WITH state_drug_totals AS (
  -- 1.  Aggregate 2014 Part-D prescriptions by state and drug
  SELECT
    nppes_provider_state                         AS state,
    UPPER(TRIM(drug_name))                       AS drug_name,
    SUM(total_claim_count)                       AS total_claims
  FROM `bigquery-public-data.cms_medicare.part_d_prescriber_2014`
  WHERE nppes_provider_state IS NOT NULL        -- keep only valid U.S. states / territories
  GROUP BY
    state,
    drug_name
),
ranked_drugs AS (
  -- 2.  Rank drugs within each state by total claims
  SELECT
    state,
    drug_name,
    total_claims,
    RANK() OVER (PARTITION BY state
                 ORDER BY total_claims DESC)     AS rnk
  FROM state_drug_totals
)
-- 3.  Return the top-ranked (most‐prescribed) drug for every state
SELECT
  state,
  drug_name   AS most_prescribed_medication,
  total_claims
FROM ranked_drugs
WHERE rnk = 1
ORDER BY state;