WITH italian_customers AS (          -- 1. all Italian customers
    SELECT c.cust_id
    FROM customers c
    JOIN countries co
      ON c.country_id = co.country_id
    WHERE co.country_name = 'Italy'
),
dec21_sales AS (                     -- 2. sales that happened in Dec-2021
    SELECT s.*
    FROM   sales  AS s
    JOIN   times  AS t
           ON s.time_id = t.time_id
    WHERE  t.calendar_year         = 2021
      AND  t.calendar_month_number = 12
),
cust_profit AS (                     -- 3. profit per Italian customer in Dec-2021
    SELECT  ic.cust_id,
            SUM( ds.amount_sold - ds.quantity_sold * COALESCE(ct.unit_cost,0) ) AS profit
    FROM    italian_customers ic
    JOIN    dec21_sales  AS ds
            ON ds.cust_id = ic.cust_id
    LEFT JOIN costs AS ct
           ON ct.prod_id   = ds.prod_id
          AND ct.time_id   = ds.time_id
          AND ct.promo_id  = ds.promo_id
          AND ct.channel_id= ds.channel_id
    GROUP BY ic.cust_id
),
tiered AS (                          -- 4. split customers into 10 equal-sized tiers
    SELECT  cust_id,
            profit,
            NTILE(10) OVER (ORDER BY profit DESC) AS tier
    FROM    cust_profit
)
-- 5. highest & lowest profit within each tier
SELECT
    tier,
    ROUND(MAX(profit),4) AS highest_profit,
    ROUND(MIN(profit),4) AS lowest_profit
FROM tiered
GROUP BY tier
ORDER BY tier;