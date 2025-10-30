SELECT
  AVG(CASE WHEN strategy_type = 'feeling-lucky-long' THEN intrinsic_value END) AS avg_intrinsic_feeling_lucky,
  AVG(CASE WHEN strategy_type = 'momentum-long' THEN intrinsic_value END) AS avg_intrinsic_momentum,
  AVG(CASE WHEN strategy_type = 'feeling-lucky-long' THEN intrinsic_value END)
    - AVG(CASE WHEN strategy_type = 'momentum-long' THEN intrinsic_value END)
    AS diff_feeling_lucky_minus_momentum
FROM `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_0_20251030_013601_b431e22d`
WHERE strategy_type IN ('feeling-lucky-long', 'momentum-long')