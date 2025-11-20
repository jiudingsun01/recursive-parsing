WITH cust_profits AS (
    /* 1) Profit for each Italian customer in Dec-2021 */
    SELECT
        s.cust_id,
        SUM(s.quantity_sold * (c.unit_price - c.unit_cost)) AS total_profit
    FROM sales      AS s
    JOIN costs      AS c  ON s.prod_id    = c.prod_id
                         AND s.time_id    = c.time_id
                         AND s.promo_id   = c.promo_id
                         AND s.channel_id = c.channel_id
    JOIN customers  AS cu ON s.cust_id    = cu.cust_id
    JOIN countries  AS co ON cu.country_id = co.country_id
    JOIN times      AS t  ON s.time_id    = t.time_id
    WHERE co.country_name        = 'Italy'
      AND t.calendar_year        = 2021
      AND t.calendar_month_number = 12
    GROUP BY s.cust_id
),
range_vals AS (
    /* 2) Overall min & max profit values */
    SELECT 
        MIN(total_profit) AS min_profit,
        MAX(total_profit) AS max_profit
    FROM cust_profits
),
bucketed AS (
    /* 3) Assign each customer to one of 10 equal-width buckets */
    SELECT
        cp.cust_id,
        cp.total_profit,
        CASE
            WHEN rv.max_profit = rv.min_profit THEN 0
            ELSE
                CASE
                    WHEN CAST(
                           (cp.total_profit - rv.min_profit) /
                           ((rv.max_profit - rv.min_profit) / 10.0)
                         AS INTEGER) = 10
                    THEN 9
                    ELSE CAST(
                           (cp.total_profit - rv.min_profit) /
                           ((rv.max_profit - rv.min_profit) / 10.0)
                         AS INTEGER)
                END
        END AS bucket_num      -- 0-based (0 … 9)
    FROM cust_profits cp
    CROSS JOIN range_vals rv
)
SELECT
    bucket_num + 1                       AS bucket,           -- 1 … 10
    COUNT(*)                             AS customers_in_bucket,
    MIN(total_profit)                    AS min_total_profit,
    MAX(total_profit)                    AS max_total_profit
FROM bucketed
GROUP BY bucket_num
ORDER BY bucket_num;