SELECT team_market, COUNT(*) AS market_count
FROM `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_4_20251030_012422_4b2717f2`
GROUP BY team_market
ORDER BY market_count DESC
LIMIT 5