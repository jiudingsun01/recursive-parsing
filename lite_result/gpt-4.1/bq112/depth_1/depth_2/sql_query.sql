SELECT
  ROUND(((w2017.avg_annual_wage - w1998.avg_annual_wage) / w1998.avg_annual_wage) * 100, 2) AS wage_growth_rate_percent,
  ROUND(((w2017.annual_cpi - w1998.annual_cpi) / w1998.annual_cpi) * 100, 2) AS cpi_growth_rate_percent,
  CASE
    WHEN ((w2017.avg_annual_wage - w1998.avg_annual_wage) / w1998.avg_annual_wage) >= ((w2017.annual_cpi - w1998.annual_cpi) / w1998.annual_cpi)
      THEN "Wage growth rate meets or exceeds CPI growth rate"
    ELSE "Wage growth rate is less than CPI growth rate"
  END AS growth_rate_comparison
FROM
  `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_1_20251030_013222_d961c2a8` w1998
JOIN
  `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_1_20251030_013222_d961c2a8` w2017
ON
  w1998.year = '1998'
  AND w2017.year = '2017'