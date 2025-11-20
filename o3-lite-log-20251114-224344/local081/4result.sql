WITH Orders1998 AS (
    SELECT orderid,
           customerid
    FROM orders
    WHERE strftime('%Y', orderdate) = '1998'
),
CustomerSpending AS (
    SELECT o.customerid,
           SUM(od.unitprice * od.quantity) AS total_spent
    FROM Orders1998 o
    JOIN order_details od ON o.orderid = od.orderid
    GROUP BY o.customerid
),
CustomerGroup AS (
    SELECT cs.customerid,
           cs.total_spent,
           cgt.groupname
    FROM CustomerSpending cs
    JOIN customergroupthreshold cgt
      ON cs.total_spent >= cgt.rangebottom
     AND cs.total_spent <= cgt.rangetop
),
TotalCustomers AS (
    SELECT COUNT(*) AS total_cnt
    FROM CustomerGroup
)
SELECT cg.groupname,
       COUNT(*) AS customer_count,
       ROUND(COUNT(*) * 100.0 / tc.total_cnt, 4) AS percentage
FROM CustomerGroup cg
CROSS JOIN TotalCustomers tc
GROUP BY cg.groupname
ORDER BY cg.groupname;