WITH customer_spend_1998 AS (
    /* 1.  Get each customer’s total (undiscounted) spending for orders placed in 1998 */
    SELECT
        o.customerid,
        SUM(od.unitprice * od.quantity) AS total_spent
    FROM orders o
    JOIN order_details od ON od.orderid = o.orderid
    WHERE o.orderdate >= '1998-01-01'
      AND o.orderdate <  '1999-01-01'
    GROUP BY o.customerid
),
customer_group AS (
    /* 2.  Assign every 1998-customer to the proper spending group */
    SELECT
        cs.customerid,
        cs.total_spent,
        cgt.groupname
    FROM customer_spend_1998 cs
    JOIN customergroupthreshold cgt
         ON cs.total_spent >= cgt.rangebottom
        AND cs.total_spent <= cgt.rangetop
),
group_stats AS (
    /* 3.  Aggregate the counts per group */
    SELECT
        cg.groupname,
        COUNT(*) AS customer_count
    FROM customer_group cg
    GROUP BY cg.groupname
)
SELECT
    gs.groupname,
    gs.customer_count,
    ROUND(gs.customer_count * 100.0 / (SELECT COUNT(*) FROM customer_group), 4) AS percentage_of_customers
FROM group_stats gs
ORDER BY gs.groupname;