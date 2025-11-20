WITH italian_customers AS (
    SELECT cu.cust_id
    FROM customers  AS cu
    JOIN countries  AS co
          ON cu.country_id = co.country_id
    WHERE co.country_name = 'Italy'
),
dec_2021_sales AS (
    SELECT s.*
    FROM sales AS s
    JOIN times AS t
          ON s.time_id = t.time_id
    WHERE t.calendar_year = 2021
      AND t.calendar_month_number = 12
),
profit_per_sale AS (
    SELECT 
        s.cust_id,
        (s.amount_sold - s.quantity_sold * c.unit_cost) AS profit
    FROM dec_2021_sales AS s
    JOIN costs AS c
          ON c.prod_id   = s.prod_id
         AND c.time_id   = s.time_id
         AND c.promo_id  = s.promo_id
         AND c.channel_id= s.channel_id
    WHERE s.cust_id IN (SELECT cust_id FROM italian_customers)
),
profit_per_customer AS (
    SELECT
        cust_id,
        SUM(profit) AS total_profit
    FROM profit_per_sale
    GROUP BY cust_id
),
tiered_profits AS (
    SELECT
        cust_id,
        total_profit,
        NTILE(10) OVER (ORDER BY total_profit) AS tier
    FROM profit_per_customer
)
SELECT
    tier                                   AS profit_tier,
    MAX(total_profit) AS highest_profit,
    MIN(total_profit) AS lowest_profit
FROM tiered_profits
GROUP BY tier
ORDER BY tier;