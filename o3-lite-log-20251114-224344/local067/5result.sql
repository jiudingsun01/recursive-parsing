WITH italian_customer_profits AS (
    /* 1.  Profit per Italian customer for December 2021 */
    SELECT
        c.cust_id,
        SUM(s.amount_sold - COALESCE(co.unit_cost,0) * s.quantity_sold) AS profit
    FROM       sales      AS s
    JOIN       customers  AS c   ON s.cust_id  = c.cust_id
    JOIN       countries  AS cn  ON c.country_id = cn.country_id
    LEFT JOIN  costs      AS co  ON  s.prod_id    = co.prod_id
                                 AND s.time_id    = co.time_id
                                 AND s.channel_id = co.channel_id
                                 AND s.promo_id   = co.promo_id
    WHERE cn.country_name = 'Italy'
      AND s.time_id BETWEEN '2021-12-01' AND '2021-12-31'
    GROUP BY c.cust_id
),
tiered AS (
    /* 2.  Put customers into ten equal‐sized profit tiers */
    SELECT
        cust_id,
        profit,
        NTILE(10) OVER (ORDER BY profit) AS tier
    FROM italian_customer_profits
)
/* 3.  For each tier, return the lowest and highest profit */
SELECT
    tier                             AS profit_tier,
    MIN(profit) AS lowest_profit,
    MAX(profit) AS highest_profit
FROM tiered
GROUP BY tier
ORDER BY tier;