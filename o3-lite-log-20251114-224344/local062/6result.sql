WITH italian_customers AS (        -- 1. all customers from Italy
    SELECT c.cust_id
    FROM customers c
    JOIN countries co
      ON c.country_id = co.country_id
    WHERE co.country_name = 'Italy'
),
dec21_sales AS (                   -- 2. sales made in December-2021
    SELECT s.*
    FROM   sales  s
    JOIN   times  t
           ON t.time_id = s.time_id
    WHERE  t.calendar_year = 2021
      AND  t.calendar_month_number = 12
),
profit_rows AS (                   -- 3. profit per individual sale line
    SELECT
           s.cust_id,
           s.quantity_sold * (ct.unit_price - ct.unit_cost) AS profit
    FROM   dec21_sales  s
    JOIN   italian_customers ic
           ON ic.cust_id = s.cust_id
    JOIN   costs ct
           ON ct.prod_id   = s.prod_id
          AND ct.time_id   = s.time_id
          AND ct.promo_id  = s.promo_id
          AND ct.channel_id= s.channel_id
),
cust_profit AS (                   -- 4. total December-2021 profit per customer
    SELECT cust_id,
           ROUND(SUM(profit),4) AS total_profit
    FROM   profit_rows
    GROUP BY cust_id
),
stats AS (                         -- 5. overall min & max to build equal-width buckets
    SELECT MIN(total_profit) AS min_profit,
           MAX(total_profit) AS max_profit
    FROM   cust_profit
),
bucketed AS (                      -- 6. assign each customer to one of 10 buckets
    SELECT
           cp.cust_id,
           cp.total_profit,
           CASE
               WHEN st.max_profit = st.min_profit THEN 1
               ELSE
                 MIN(10,
                     CAST( ((cp.total_profit - st.min_profit) /
                           ((st.max_profit - st.min_profit) / 10.0)) AS INTEGER) + 1)
           END AS bucket
    FROM   cust_profit cp
    CROSS JOIN stats st
)
-- 7. final report: per bucket, customer count and profit range
SELECT
       bucket                                   AS bucket_number,
       COUNT(*)                                 AS customer_count,
       ROUND(MIN(total_profit),4)               AS bucket_min_profit,
       ROUND(MAX(total_profit),4)               AS bucket_max_profit
FROM   bucketed
GROUP  BY bucket
ORDER BY bucket;