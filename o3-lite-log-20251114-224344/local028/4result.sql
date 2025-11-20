WITH months(month_num) AS (
    SELECT '01' UNION ALL
    SELECT '02' UNION ALL
    SELECT '03' UNION ALL
    SELECT '04' UNION ALL
    SELECT '05' UNION ALL
    SELECT '06' UNION ALL
    SELECT '07' UNION ALL
    SELECT '08' UNION ALL
    SELECT '09' UNION ALL
    SELECT '10' UNION ALL
    SELECT '11' UNION ALL
    SELECT '12'
)
SELECT
    months.month_num                          AS month,
    COALESCE(SUM(CASE 
                   WHEN strftime('%Y', o.order_purchase_timestamp) = '2016' THEN 1 
                 END), 0)                     AS "2016",
    COALESCE(SUM(CASE 
                   WHEN strftime('%Y', o.order_purchase_timestamp) = '2017' THEN 1 
                 END), 0)                     AS "2017",
    COALESCE(SUM(CASE 
                   WHEN strftime('%Y', o.order_purchase_timestamp) = '2018' THEN 1 
                 END), 0)                     AS "2018"
FROM months
LEFT JOIN olist_orders o
       ON strftime('%m', o.order_purchase_timestamp) = months.month_num
      AND o.order_status = 'delivered'
      AND strftime('%Y', o.order_purchase_timestamp) IN ('2016', '2017', '2018')
GROUP BY months.month_num
ORDER BY months.month_num;