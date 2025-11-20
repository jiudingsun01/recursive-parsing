WITH italian_customers AS (
    /* 1.  Italian customers only */
    SELECT  c.cust_id
    FROM    customers  c
    JOIN    countries  cn ON c.country_id = cn.country_id
    WHERE   cn.country_name = 'Italy'
), cust_profits AS (
    /* 2.  Total profit for each Italian customer in December-2021          */
    /*     profit = quantity_sold * (unit_price – unit_cost)               */
    SELECT  ic.cust_id,
            SUM(s.quantity_sold * (co.unit_price - co.unit_cost)) AS total_profit
    FROM            italian_customers  ic
    JOIN            sales      s  ON s.cust_id = ic.cust_id
    JOIN            times      t  ON t.time_id = s.time_id
    JOIN            costs      co ON  co.prod_id   = s.prod_id
                                 AND co.time_id    = s.time_id
                                 AND co.promo_id   = s.promo_id
                                 AND co.channel_id = s.channel_id
    WHERE           t.calendar_month_number = 12
      AND           t.calendar_year         = 2021
    GROUP BY        ic.cust_id
), bounds AS (
    /* 3.  Overall min & max total profits (needed for equal-width buckets) */
    SELECT  MIN(total_profit) AS min_profit,
            MAX(total_profit) AS max_profit
    FROM    cust_profits
), bucketed AS (
    /* 4.  Put every customer into one of 10 equal intervals               */
    SELECT  cp.cust_id,
            cp.total_profit,
            CASE
                 /* If all profits are identical, everybody goes to bucket 1 */
                 WHEN b.max_profit = b.min_profit                      THEN 0
                 /* Ensure the absolute maximum lands in bucket 10          */
                 WHEN cp.total_profit = b.max_profit                   THEN 9
                 /* Otherwise: floor of position inside the range           */
                 ELSE CAST( ( (cp.total_profit - b.min_profit) /
                             ((b.max_profit - b.min_profit) / 10.0) ) AS INTEGER )
            END AS bucket_index
    FROM    cust_profits cp
    CROSS JOIN bounds b
), results AS (
    /* 5.  Translate index (0-9) to bucket number (1-10) and aggregate     */
    SELECT  bucket_index + 1       AS bucket_number,
            COUNT(*)               AS num_customers,
            MIN(total_profit)      AS min_total_profit,
            MAX(total_profit)      AS max_total_profit
    FROM    bucketed
    GROUP BY bucket_index
)
SELECT  bucket_number,
        num_customers,
        ROUND(min_total_profit, 4) AS min_total_profit,
        ROUND(max_total_profit, 4) AS max_total_profit
FROM    results
ORDER BY bucket_number;