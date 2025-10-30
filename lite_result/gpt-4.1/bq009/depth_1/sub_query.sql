SELECT
  traffic_source,
  SUM(total_transaction_revenue) AS total_revenue
FROM
  `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_0_20251029_231319_e43410e9`
GROUP BY
  traffic_source
ORDER BY
  total_revenue DESC