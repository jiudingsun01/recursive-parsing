WITH customer_totals AS (
    -- 1. Total amount each customer spent on orders placed in 1998
    SELECT 
        o.customerid,
        SUM(od.unitprice * od.quantity) AS total_spent
    FROM orders AS o
    JOIN order_details AS od
        ON od.orderid = o.orderid
    WHERE strftime('%Y', o.orderdate) = '1998'
    GROUP BY o.customerid
),
customer_groups AS (
    -- 2. Attach a spending group to each customer
    SELECT 
        ct.customerid,
        ct.total_spent,
        cgt.groupname
    FROM customer_totals AS ct
    JOIN customergroupthreshold AS cgt
      ON ct.total_spent >= cgt.rangebottom
     AND ct.total_spent <= cgt.rangetop
),
group_counts AS (
    -- 3. Number of customers in each spending group
    SELECT 
        groupname,
        COUNT(*) AS customer_count
    FROM customer_groups
    GROUP BY groupname
),
total_customers AS (
    -- 4. Total number of customers who ordered in 1998
    SELECT COUNT(*) AS total_count FROM customer_totals
)
-- 5. Final result: count and percentage of total for each group
SELECT
    gc.groupname,
    gc.customer_count,
    ROUND(gc.customer_count * 100.0 / tc.total_count, 4) AS percentage_of_total
FROM group_counts AS gc
CROSS JOIN total_customers AS tc
ORDER BY gc.groupname;