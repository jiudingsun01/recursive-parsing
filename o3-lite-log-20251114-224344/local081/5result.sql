WITH Orders_1998 AS (
    -- 1. Orders placed in 1998
    SELECT
        orderid,
        customerid
    FROM orders
    WHERE orderdate BETWEEN '1998-01-01' AND '1998-12-31'
),
Customer_Spend AS (
    -- 2. Total amount each customer spent in 1998
    SELECT
        o.customerid,
        SUM(od.unitprice * od.quantity) AS total_spent
    FROM Orders_1998 AS o
    JOIN order_details AS od
      ON od.orderid = o.orderid
    GROUP BY o.customerid
),
Customer_Group AS (
    -- 3. Assign each customer to a spending group
    SELECT
        cs.customerid,
        cs.total_spent,
        cgt.groupname
    FROM Customer_Spend AS cs
    JOIN customergroupthreshold AS cgt
      ON cs.total_spent >= cgt.rangebottom
     AND cs.total_spent <= cgt.rangetop
),
Group_Counts AS (
    -- 4. Count customers in each group
    SELECT
        groupname,
        COUNT(DISTINCT customerid) AS customer_count
    FROM Customer_Group
    GROUP BY groupname
),
Total_Customers AS (
    -- 5. Total number of customers who placed orders in 1998
    SELECT COUNT(DISTINCT customerid) AS total_cnt
    FROM Customer_Spend
)
-- 6. Final result: count and percentage of customers per group
SELECT
    gc.groupname,
    gc.customer_count,
    ROUND( (gc.customer_count * 100.0) / tc.total_cnt, 2) AS percentage_of_total
FROM Group_Counts AS gc
CROSS JOIN Total_Customers AS tc
ORDER BY gc.groupname;