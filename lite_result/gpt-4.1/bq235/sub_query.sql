SELECT 
  COALESCE(ip.provider_id, op.provider_id) AS provider_id,
  COALESCE(ip.provider_name, op.provider_name) AS provider_name,
  AVG(ip.average_total_payments) AS avg_inpatient_payment,
  AVG(op.average_total_payments) AS avg_outpatient_payment
FROM `bigquery-public-data.cms_medicare.inpatient_charges_2014` ip
FULL OUTER JOIN `bigquery-public-data.cms_medicare.outpatient_charges_2014` op
  ON ip.provider_id = op.provider_id AND ip.provider_name = op.provider_name
GROUP BY provider_id, provider_name
ORDER BY provider_id