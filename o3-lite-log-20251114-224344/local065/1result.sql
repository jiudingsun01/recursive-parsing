WITH delivered_orders AS (
    /* keep only orders that were actually delivered */
    SELECT  cco.order_id,
            cco.pizza_id
    FROM    pizza_clean_runner_orders  AS cro
    JOIN    pizza_clean_customer_orders AS cco
           ON cro.order_id = cco.order_id
    WHERE   cro.cancellation IS NULL
),
extras_per_order AS (
    /* total number of charged extra toppings for each order */
    SELECT  order_id,
            COALESCE(SUM(extras_count),0) AS extras_cnt
    FROM    pizza_get_extras
    GROUP BY order_id
),
revenue_per_order AS (
    SELECT  d.order_id,
            /* base pizza price */
            CASE 
                WHEN d.pizza_id = 1 THEN 12   -- Meat Lovers
                WHEN d.pizza_id = 2 THEN 10   -- Vegetarian
                ELSE 0
            END                                     AS base_price,
            e.extras_cnt                            AS extras_cnt
    FROM        delivered_orders  AS d
    LEFT JOIN   extras_per_order AS e
           ON    d.order_id = e.order_id
)
SELECT  SUM(base_price + extras_cnt) AS total_income
FROM    revenue_per_order;