SELECT 
  provider_id,
  provider_name,
  avg_inpatient_payment,
  avg_outpatient_payment,
  (avg_inpatient_payment + avg_outpatient_payment) AS combined_avg_cost
FROM `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_0_20251029_234136_c616d4be`
ORDER BY combined_avg_cost DESC
LIMIT 1