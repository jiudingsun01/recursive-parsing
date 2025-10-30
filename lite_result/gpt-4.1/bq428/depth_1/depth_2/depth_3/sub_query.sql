SELECT team_market, COUNT(*) AS frequency
FROM `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_2_20251030_012325_869b313a`
GROUP BY team_market
ORDER BY frequency DESC
LIMIT 5