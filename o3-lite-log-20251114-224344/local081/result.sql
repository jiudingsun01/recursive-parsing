WITH customer_spending AS (
    -- 1.  Total amount spent by each customer (orders placed in 1998, ignoring discounts)
    SELECT 
        o.customerid,
        SUM(od.unitprice * od.quantity) AS total_spent
    FROM orders AS o
    JOIN order_details AS od
      ON o.orderid = od.orderid
    WHERE o.orderdate BETWEEN '1998-01-01' AND '1998-12-31'
    GROUP BY o.customerid
),
customer_group AS (
    -- 2.  Assign each customer to a spending group
    SELECT 
        cs.customerid,
        cs.total_spent,
        cgt.groupname
    FROM customer_spending AS cs
    JOIN customergroupthreshold AS cgt
      ON cs.total_spent >= cgt.rangebottom
     AND cs.total_spent <= cgt.rangetop
),
total_customers AS (
    -- 3.  Total number of customers who placed orders in 1998
    SELECT COUNT(*) AS cnt FROM customer_group
)
-- 4.  Count and percentage of customers in each spending group
SELECT
    cg.groupname,
    COUNT(*) AS customer_count,
    ROUND( (COUNT(*) * 100.0) / (SELECT cnt FROM total_customers), 4) AS percentage_of_total
FROM customer_group AS cg
GROUP BY cg.groupname
ORDER BY cg.groupname;