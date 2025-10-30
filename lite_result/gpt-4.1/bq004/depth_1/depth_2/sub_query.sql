SELECT DISTINCT fullVisitorId
FROM `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_1_20251029_232150_2ed540ff`
WHERE v2ProductName LIKE '%YouTube%'
  AND date BETWEEN '20170701' AND '20170731'
  AND productQuantity > 0