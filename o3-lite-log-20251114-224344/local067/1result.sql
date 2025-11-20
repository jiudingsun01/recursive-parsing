WITH customer_profits AS (
    /* 1.  Profit for every Italian customer coming from December 2021 sales  */
    SELECT
        s.cust_id,
        SUM( 
              s.amount_sold 
            - COALESCE(co.unit_cost,0) * s.quantity_sold
        ) AS profit
    FROM sales            AS s
    JOIN customers        AS cu  ON cu.cust_id   = s.cust_id
    JOIN countries        AS coo ON coo.country_id = cu.country_id
    LEFT JOIN costs       AS co  ON  co.prod_id   = s.prod_id
                                 AND co.time_id   = s.time_id
                                 AND co.channel_id= s.channel_id
                                 AND co.promo_id  = s.promo_id
    WHERE
          coo.country_name = 'Italy'
      AND s.time_id BETWEEN '2021-12-01' AND '2021-12-31'
    GROUP BY s.cust_id
),
/* 2.  Divide customers into ten equally-sized tiers (deciles) */
tiered AS (
    SELECT
        cust_id,
        profit,
        NTILE(10) OVER (ORDER BY profit) AS tier
    FROM customer_profits
),
/* 3.  Highest and lowest profit within each tier */
tier_extremes AS (
    SELECT
        tier,
        MAX(profit) AS highest_profit,
        MIN(profit) AS lowest_profit
    FROM tiered
    GROUP BY tier
)
SELECT
    tier,
    ROUND(highest_profit,4) AS highest_profit,
    ROUND(lowest_profit ,4) AS lowest_profit
FROM tier_extremes
ORDER BY tier;