WITH italian_sales AS (
    /* 1.  Sales to Italian customers in Dec-2021 with their profit per row */
    SELECT
        cu.cust_id,
        s.quantity_sold * (c.unit_price - c.unit_cost)            AS row_profit
    FROM sales      AS s
    JOIN customers  AS cu  ON cu.cust_id = s.cust_id
    JOIN countries  AS co  ON co.country_id = cu.country_id
    JOIN times      AS t   ON t.time_id   = s.time_id
    JOIN costs      AS c   ON c.prod_id   = s.prod_id
                           AND c.time_id  = s.time_id
                           AND c.promo_id = s.promo_id
                           AND c.channel_id = s.channel_id
    WHERE co.country_name = 'Italy'
      AND t.calendar_year  = 2021
      AND t.calendar_month_number = 12
),
per_customer AS (
    /* 2.  Total December-2021 profit per Italian customer */
    SELECT
        cust_id,
        SUM(row_profit) AS total_profit
    FROM italian_sales
    GROUP BY cust_id
),
stats AS (
    /* 3.  Overall min & max profit to build equal-width buckets */
    SELECT
        MIN(total_profit) AS min_profit,
        MAX(total_profit) AS max_profit
    FROM per_customer
),
bucketed AS (
    /* 4.  Assign each customer to one of 10 equal-width buckets (1-10) */
    SELECT
        pc.cust_id,
        pc.total_profit,
        CASE
            WHEN stats.max_profit = stats.min_profit THEN 1
            ELSE
                /* width of each interval */
                CASE 
                    WHEN pc.total_profit = stats.max_profit THEN 10
                    ELSE CAST( ( (pc.total_profit - stats.min_profit) 
                                 / ( (stats.max_profit - stats.min_profit) / 10.0 ) ) AS INTEGER) + 1
                END
        END AS bucket_num
    FROM per_customer AS pc
    CROSS JOIN stats
)
SELECT
    bucket_num                       AS bucket_number,
    COUNT(*)                         AS customer_count,
    ROUND(MIN(total_profit), 4)      AS min_total_profit,
    ROUND(MAX(total_profit), 4)      AS max_total_profit
FROM bucketed
GROUP BY bucket_num
ORDER BY bucket_number;