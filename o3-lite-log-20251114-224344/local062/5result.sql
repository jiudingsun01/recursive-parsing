WITH italian_customers AS (          -- all customers that live in Italy
    SELECT c.cust_id
    FROM customers   AS c
    JOIN countries   AS co
          ON c.country_id = co.country_id
    WHERE co.country_iso_code = 'IT'
),
dec2021_sales AS (                   -- Italian sales that happened in December-2021
    SELECT s.prod_id,
           s.cust_id,
           s.time_id,
           s.channel_id,
           s.promo_id,
           s.quantity_sold,
           ct.unit_price,
           ct.unit_cost
    FROM   sales  AS s
    JOIN   costs  AS ct
           ON  ct.prod_id   = s.prod_id
           AND ct.time_id   = s.time_id
           AND ct.channel_id= s.channel_id
           AND ct.promo_id  = s.promo_id
    WHERE  s.time_id BETWEEN '2021-12-01' AND '2021-12-31'
      AND  s.cust_id IN (SELECT cust_id FROM italian_customers)
),
profit_per_customer AS (             -- total December-2021 profit per Italian customer
    SELECT ic.cust_id,
           COALESCE( SUM( s.quantity_sold * (s.unit_price - s.unit_cost) ), 0 ) 
           AS total_profit
    FROM   italian_customers ic
    LEFT JOIN dec2021_sales s
           ON s.cust_id = ic.cust_id
    GROUP BY ic.cust_id
),
stats AS (                           -- overall min, max and bucket width
    SELECT MIN(total_profit) AS min_p,
           MAX(total_profit) AS max_p,
           (MAX(total_profit) - MIN(total_profit)) / 10.0 AS width
    FROM   profit_per_customer
),
bucketed AS (                        -- assign each customer to a bucket 1 … 10
    SELECT p.cust_id,
           p.total_profit,
           CASE
               WHEN st.width = 0 THEN 10                          -- all profits equal
               WHEN p.total_profit = st.max_p THEN 10             -- put the very top into bucket 10
               ELSE CAST( ((p.total_profit - st.min_p) / st.width) AS INTEGER ) + 1
           END AS bucket
    FROM   profit_per_customer p
    CROSS JOIN stats st
)
SELECT bucket                              AS bucket_number,
       COUNT(*)                            AS customer_count,
       MIN(total_profit)                   AS min_total_profit,
       MAX(total_profit)                   AS max_total_profit
FROM   bucketed
GROUP BY bucket
ORDER BY bucket;