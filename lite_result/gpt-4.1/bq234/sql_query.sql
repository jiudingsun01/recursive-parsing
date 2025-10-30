SELECT
  nppes_provider_state,
  drug_name,
  SUM(total_claim_count) AS total_prescriptions
FROM
  `bigquery-public-data.cms_medicare.part_d_prescriber_2014`
GROUP BY
  nppes_provider_state,
  drug_name
QUALIFY
  ROW_NUMBER() OVER (PARTITION BY nppes_provider_state ORDER BY SUM(total_claim_count) DESC) = 1