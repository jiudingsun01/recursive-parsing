SELECT drug_name
FROM (
  SELECT drug_name, SUM(total_claim_count) AS total_claims
  FROM `bigquery-public-data.cms_medicare.part_d_prescriber_2014`
  WHERE nppes_provider_state = 'NY'
  GROUP BY drug_name
)
ORDER BY total_claims DESC
LIMIT 1