WITH customer_totals AS (
    /* 1.  Total amount each customer spent on 1998 orders (ignoring discounts) */
    SELECT
        o.customerid,
        SUM(od.unitprice * od.quantity) AS total_spent
    FROM orders            AS o
    JOIN order_details     AS od ON od.orderid = o.orderid
    WHERE substr(o.orderdate, 1, 4) = '1998'
    GROUP BY o.customerid
),
group_assignment AS (
    /* 2.  Match each customer’s total to the appropriate spending group */
    SELECT
        ct.customerid,
        ct.total_spent,
        cgt.groupname
    FROM customer_totals        AS ct
    JOIN customergroupthreshold AS cgt
         ON ct.total_spent >= cgt.rangebottom
        AND ct.total_spent <= cgt.rangetop
),
total_customers AS (
    /* 3.  Count of all customers who ordered in 1998 */
    SELECT COUNT(*) AS total_cnt
    FROM customer_totals
)
SELECT
    ga.groupname,
    COUNT(DISTINCT ga.customerid)                               AS customers_count,
    ROUND(
        COUNT(DISTINCT ga.customerid) * 100.0 /
        (SELECT total_cnt FROM total_customers), 4
    )                                                           AS percentage_of_customers
FROM group_assignment AS ga
GROUP BY ga.groupname
ORDER BY ga.groupname;