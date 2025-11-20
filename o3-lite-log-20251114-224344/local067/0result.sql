WITH italian_sales AS (
    SELECT
        s.cust_id,
        s.prod_id,
        s.time_id,
        s.channel_id,
        s.promo_id,
        s.quantity_sold,
        s.amount_sold
    FROM customers        AS c
    JOIN countries        AS co ON c.country_id = co.country_id
    JOIN sales            AS s  ON c.cust_id     = s.cust_id
    WHERE co.country_name = 'Italy'
      AND s.time_id BETWEEN '2021-12-01' AND '2021-12-31'
),
sales_profit AS (
    SELECT
        isal.cust_id,
        (isal.amount_sold - ct.unit_cost * isal.quantity_sold) AS profit
    FROM italian_sales AS isal
    JOIN costs         AS ct
         ON  ct.prod_id   = isal.prod_id
         AND ct.time_id   = isal.time_id
         AND ct.promo_id  = isal.promo_id
         AND ct.channel_id= isal.channel_id
),
customer_profit AS (
    SELECT
        cust_id,
        SUM(profit) AS total_profit
    FROM sales_profit
    GROUP BY cust_id
),
ranked AS (
    SELECT
        cust_id,
        total_profit,
        NTILE(10) OVER (ORDER BY total_profit DESC) AS tier
    FROM customer_profit
)
SELECT
    tier,
    ROUND(MAX(total_profit), 4) AS highest_profit,
    ROUND(MIN(total_profit), 4) AS lowest_profit
FROM ranked
GROUP BY tier
ORDER BY tier;