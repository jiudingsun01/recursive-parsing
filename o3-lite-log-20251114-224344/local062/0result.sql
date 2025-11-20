WITH
-- 1. Italian customers
italian_customers AS (
    SELECT cu.cust_id
    FROM customers cu
    JOIN countries co
      ON cu.country_id = co.country_id
    WHERE co.country_name = 'Italy'
),

-- 2. Profit per Italian customer for December-2021
customer_profits AS (
    SELECT  s.cust_id,
            SUM(s.quantity_sold * (c.unit_price - c.unit_cost)) AS total_profit
    FROM    italian_customers ic
    JOIN    sales  s
           ON s.cust_id = ic.cust_id
    JOIN    costs  c
           ON c.prod_id   = s.prod_id
          AND c.time_id   = s.time_id
          AND c.channel_id= s.channel_id
          AND c.promo_id  = s.promo_id
    WHERE   s.time_id BETWEEN '2021-12-01' AND '2021-12-31'
    GROUP BY s.cust_id
),

-- 3. Range statistics needed for bucket calculation
stats AS (
    SELECT  MIN(total_profit) AS min_profit,
            MAX(total_profit) AS max_profit,
            CASE
                WHEN MAX(total_profit) = MIN(total_profit) THEN 0
                ELSE (MAX(total_profit) - MIN(total_profit)) / 10.0
            END AS width
    FROM    customer_profits
),

-- 4. Assign each customer to one of ten buckets
bucketed AS (
    SELECT  cp.cust_id,
            cp.total_profit,
            CASE
                WHEN stats.width = 0 THEN 1                                      -- all the same profit
                ELSE
                    CASE                                                      -- normal case
                        WHEN CAST((cp.total_profit - stats.min_profit) / stats.width AS INTEGER) >= 10
                             THEN 10                                           -- put exact-max into last bucket
                        ELSE CAST((cp.total_profit - stats.min_profit) / stats.width AS INTEGER) + 1
                    END
            END AS bucket_number
    FROM    customer_profits cp, stats
)

-- 5. Final result: size and profit range of each bucket
SELECT  bucket_number                          AS bucket,
        COUNT(*)                               AS number_of_customers,
        MIN(total_profit)                      AS min_total_profit,
        MAX(total_profit)                      AS max_total_profit
FROM    bucketed
GROUP  BY bucket_number
ORDER BY bucket_number;