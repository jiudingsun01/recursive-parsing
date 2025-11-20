WITH italian_customer_profits AS (
    -- 1.  Profit per Italian customer for sales made in December 2021
    SELECT
        c.cust_id,
        SUM(s.amount_sold - IFNULL(co.unit_cost,0) * s.quantity_sold) AS profit
    FROM customers          AS c
    JOIN countries          AS cn ON cn.country_id = c.country_id
    JOIN sales              AS s  ON s.cust_id     = c.cust_id
    JOIN costs              AS co ON co.prod_id    = s.prod_id
                                 AND co.time_id    = s.time_id
                                 AND co.channel_id = s.channel_id
                                 AND co.promo_id   = s.promo_id
    WHERE cn.country_name = 'Italy'
      AND s.time_id BETWEEN '2021-12-01' AND '2021-12-31'
    GROUP BY c.cust_id
),
tiered_profits AS (
    -- 2.  Divide customers into 10 equal-sized profit tiers (1 = lowest, 10 = highest)
    SELECT
        cust_id,
        profit,
        NTILE(10) OVER (ORDER BY profit) AS tier
    FROM italian_customer_profits
)
-- 3.  For each tier return lowest and highest profit
SELECT
    tier,
    MIN(profit) AS lowest_profit,
    MAX(profit) AS highest_profit
FROM tiered_profits
GROUP BY tier
ORDER BY tier;