SELECT
  t.fullVisitorId,
  t.visitId,
  t.visitStartTime,
  t.date,
  t.v2ProductName,
  t.productQuantity
FROM `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_0_20251029_232130_b645755f` t
WHERE
  t.date BETWEEN '20170701' AND '20170731'
  AND t.fullVisitorId IN (
    SELECT DISTINCT fullVisitorId
    FROM `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_0_20251029_232130_b645755f`
    WHERE
      date BETWEEN '20170701' AND '20170731'
      AND LOWER(v2ProductName) LIKE '%youtube%'
      AND productQuantity > 0
  )