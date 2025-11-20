SELECT
    h.hub_id,
    h.hub_name,
    sub.order_year,
    sub.feb_count,
    sub.mar_count,
    ROUND( (sub.mar_count - sub.feb_count) * 1.0 / sub.feb_count * 100 , 2) AS percent_increase
FROM (
    SELECT
        s.hub_id,
        o.order_created_year            AS order_year,
        SUM(CASE WHEN o.order_created_month = 2 THEN 1 ELSE 0 END) AS feb_count,
        SUM(CASE WHEN o.order_created_month = 3 THEN 1 ELSE 0 END) AS mar_count
    FROM orders  AS o
    JOIN stores  AS s ON o.store_id = s.store_id
    WHERE o.order_status = 'FINISHED'
      AND o.order_created_month IN (2, 3)
    GROUP BY
        s.hub_id,
        o.order_created_year
) AS sub
JOIN hubs AS h
  ON h.hub_id = sub.hub_id
WHERE
      sub.feb_count > 0
  AND sub.mar_count > sub.feb_count * 1.20;