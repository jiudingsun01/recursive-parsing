WITH italian_customers AS (
    SELECT c.cust_id
    FROM customers c
    JOIN countries co
      ON c.country_id = co.country_id
    WHERE co.country_name = 'Italy'
),
profits_per_customer AS (
    SELECT  s.cust_id,
            SUM(s.quantity_sold * (ct.unit_price - ct.unit_cost)) AS total_profit
    FROM    sales  s
    JOIN    costs  ct
           ON ct.prod_id   = s.prod_id
          AND ct.time_id   = s.time_id
          AND ct.promo_id  = s.promo_id
          AND ct.channel_id= s.channel_id
    JOIN    times  t
           ON t.time_id = s.time_id
    JOIN    italian_customers ic
           ON ic.cust_id = s.cust_id
    WHERE   t.calendar_month_number = 12
      AND   t.calendar_year        = 2021
    GROUP BY s.cust_id
),
range_vals AS (
    SELECT  MIN(total_profit) AS min_profit,
            MAX(total_profit) AS max_profit
    FROM    profits_per_customer
),
buckets AS (
    SELECT  p.cust_id,
            p.total_profit,
            CASE
                WHEN rv.max_profit = rv.min_profit THEN 1
                WHEN p.total_profit = rv.max_profit THEN 10
                ELSE CAST(
                         ( (p.total_profit - rv.min_profit) /
                           ( (rv.max_profit - rv.min_profit) / 10.0 )
                         ) AS INTEGER) + 1
            END AS bucket_id
    FROM    profits_per_customer p
    CROSS JOIN range_vals rv
)
SELECT  bucket_id       AS bucket,
        COUNT(*)        AS customer_count,
        MIN(total_profit) AS min_total_profit,
        MAX(total_profit) AS max_total_profit
FROM    buckets
GROUP BY bucket_id
ORDER BY bucket_id;