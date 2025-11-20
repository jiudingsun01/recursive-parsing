WITH italian_customers AS (
    -- 1. All customers whose country is Italy
    SELECT cu.cust_id
    FROM customers AS cu
    JOIN countries  AS co
          ON cu.country_id = co.country_id
    WHERE co.country_name = 'Italy'
),
dec2021_sales AS (
    -- 2. Sales made by those customers during December 2021
    SELECT s.cust_id,
           s.amount_sold,
           s.quantity_sold,
           c.unit_cost
    FROM sales  AS s
    JOIN italian_customers AS ic
          ON ic.cust_id = s.cust_id
    LEFT JOIN costs AS c               -- match cost data (may be missing)
           ON c.prod_id   = s.prod_id
          AND c.time_id   = s.time_id
          AND c.promo_id  = s.promo_id
          AND c.channel_id= s.channel_id
    WHERE s.time_id BETWEEN '2021-12-01' AND '2021-12-31'
),
customer_profit AS (
    -- 3. Total December-2021 profit per Italian customer
    SELECT
        cust_id,
        SUM(amount_sold - quantity_sold * COALESCE(unit_cost,0)) AS total_profit
    FROM dec2021_sales
    GROUP BY cust_id
),
customer_tiers AS (
    -- 4. Divide customers into 10 equally sized tiers by profit
    SELECT
        cust_id,
        total_profit,
        NTILE(10) OVER (ORDER BY total_profit) AS tier
    FROM customer_profit
)
-- 5. For each tier, provide the lowest and highest profit
SELECT
    tier,
    ROUND(MIN(total_profit),4) AS lowest_profit,
    ROUND(MAX(total_profit),4) AS highest_profit
FROM customer_tiers
GROUP BY tier
ORDER BY tier;