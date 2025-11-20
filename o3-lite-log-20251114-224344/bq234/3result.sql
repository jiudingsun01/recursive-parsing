-- Most prescribed medication (by total claim count) in each U.S. state for 2014
WITH state_drug_totals AS (
  SELECT
    nppes_provider_state AS state,
    UPPER(drug_name)        AS medication,
    SUM(total_claim_count)  AS total_claims
  FROM
    `bigquery-public-data.cms_medicare.part_d_prescriber_2014`
  WHERE
    nppes_provider_state IS NOT NULL      -- ensure state information exists
    AND LENGTH(nppes_provider_state) = 2  -- keep standard 2-letter state codes
  GROUP BY
    state,
    medication
),
ranked AS (
  SELECT
    state,
    medication,
    total_claims,
    ROW_NUMBER() OVER (PARTITION BY state ORDER BY total_claims DESC) AS rn
  FROM
    state_drug_totals
)
SELECT
  state,
  medication AS most_prescribed_medication,
  total_claims
FROM
  ranked
WHERE
  rn = 1          -- keep the top-ranked (highest claim count) medication per state
ORDER BY
  state;