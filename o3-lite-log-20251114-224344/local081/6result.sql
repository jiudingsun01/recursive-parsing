WITH customer_totals AS (
    /* 1.  Total amount each customer spent on orders placed in 1998           */
    SELECT  o.customerid,
            SUM(od.unitprice * od.quantity) AS total_spent
    FROM    orders         AS o
    JOIN    order_details  AS od ON od.orderid = o.orderid
    WHERE   strftime('%Y', o.orderdate) = '1998'          -- only orders from 1998
    GROUP BY o.customerid
),
customer_groups AS (
    /* 2.  Assign every customer to a spending group based on thresholds       */
    SELECT  ct.customerid,
            ct.total_spent,
            cgt.groupname
    FROM    customer_totals        AS ct
    JOIN    customergroupthreshold AS cgt
           ON ct.total_spent >= cgt.rangebottom
          AND ct.total_spent <= cgt.rangetop
),
group_counts AS (
    /* 3.  Count customers in each group                                       */
    SELECT  cg.groupname,
            COUNT(*) AS customer_count
    FROM    customer_groups cg
    GROUP BY cg.groupname
)
SELECT  gc.groupname,
        gc.customer_count,
        ROUND( gc.customer_count * 100.0 / (SELECT COUNT(*) FROM customer_totals), 4) 
        AS percentage_of_total
FROM    group_counts gc
ORDER BY gc.groupname;