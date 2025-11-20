WITH italian_customers AS (
    SELECT c.cust_id
    FROM customers        AS c
    JOIN countries        AS co ON c.country_id = co.country_id
    WHERE co.country_name = 'Italy'
),
-- sales made by Italian customers in December 2021
dec21_sales AS (
    SELECT s.*
    FROM   sales  AS s
    JOIN   times  AS t   ON s.time_id = t.time_id
    WHERE  t.calendar_year = 2021
      AND  t.calendar_month_number = 12
      AND  s.cust_id IN (SELECT cust_id FROM italian_customers)
),
-- profit for each individual sales row
sale_profit AS (
    SELECT 
        ds.cust_id,
        ds.amount_sold
          - COALESCE(c.unit_cost,0) * ds.quantity_sold   AS profit
    FROM   dec21_sales  AS ds
    LEFT JOIN costs     AS c
           ON  c.prod_id   = ds.prod_id
           AND c.time_id   = ds.time_id
           AND c.channel_id= ds.channel_id
           AND c.promo_id  = ds.promo_id
),
-- total December-2021 profit per customer
customer_profit AS (
    SELECT
        cust_id,
        SUM(profit) AS total_profit
    FROM   sale_profit
    GROUP BY cust_id
),
-- divide customers into 10 equal-sized tiers (deciles) by profit
tiered AS (
    SELECT
        cust_id,
        total_profit,
        NTILE(10) OVER (ORDER BY total_profit) AS tier
    FROM   customer_profit
)
-- highest and lowest profit within each tier
SELECT
    tier                                   AS tier_number,
    MIN(total_profit) AS lowest_profit,
    MAX(total_profit) AS highest_profit
FROM   tiered
GROUP  BY tier
ORDER  BY tier;