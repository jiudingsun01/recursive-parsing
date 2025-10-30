SELECT 
  productName,
  productSKU,
  SUM(productQuantity) AS total_quantity,
  SUM(productRevenue) AS total_revenue
FROM `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_0_20251029_231036_c0ca85f7`
WHERE 
  date BETWEEN '20170701' AND '20170731'
  AND productName != 'Youtube Men’s Vintage Henley'
GROUP BY productName, productSKU
ORDER BY total_revenue DESC, total_quantity DESC
LIMIT 1