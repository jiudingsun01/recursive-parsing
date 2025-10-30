SELECT 
  ts5.traffic_source,
  ROUND((MAX(ts0.total_transaction_revenue) - MIN(ts0.total_transaction_revenue)) / 1000000, 2) AS revenue_spread_millions
FROM `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_5_20251029_231500_e565bbe4` ts5
JOIN `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_0_20251029_231319_e43410e9` ts0
  ON ts5.traffic_source = ts0.traffic_source
GROUP BY ts5.traffic_source