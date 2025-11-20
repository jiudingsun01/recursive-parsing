WITH italian_customers AS (
    SELECT c.cust_id
    FROM customers AS c
    JOIN countries AS co
          ON c.country_id = co.country_id
    WHERE co.country_name = 'Italy'
),
profits AS (
    SELECT  s.cust_id,
            s.quantity_sold * (ct.unit_price - ct.unit_cost) AS profit
    FROM sales  AS s
    JOIN costs  AS ct
          ON  ct.prod_id   = s.prod_id
          AND ct.time_id   = s.time_id
          AND ct.channel_id= s.channel_id
          AND ct.promo_id  = s.promo_id
    JOIN italian_customers AS ic
          ON ic.cust_id = s.cust_id
    WHERE s.time_id BETWEEN '2021-12-01' AND '2021-12-31'
),
cust_profits AS (
    SELECT  cust_id,
            SUM(profit) AS total_profit
    FROM profits
    GROUP BY cust_id
),
stats AS (
    SELECT MIN(total_profit) AS min_total,
           MAX(total_profit) AS max_total
    FROM cust_profits
),
bucketed AS (
    SELECT  cp.cust_id,
            cp.total_profit,
            CASE
                WHEN st.max_total = st.min_total THEN 0
                WHEN cp.total_profit = st.max_total THEN 9
                ELSE CAST( (cp.total_profit - st.min_total) / 
                           ( (st.max_total - st.min_total) / 10.0 ) AS INTEGER)
            END AS bucket_index
    FROM cust_profits AS cp
    CROSS JOIN stats AS st
)
SELECT  bucket_index + 1            AS bucket_number,
        COUNT(*)                    AS number_of_customers,
        MIN(total_profit)           AS min_total_profit,
        MAX(total_profit)           AS max_total_profit
FROM bucketed
GROUP BY bucket_index
ORDER BY bucket_number;