WITH valid_orders AS (
    /* keep only orders that were actually delivered (no cancellation) */
    SELECT  c.order_id,
            c.pizza_id,
            CASE 
                WHEN c.pizza_id = 1 THEN 12      -- Meatlovers price
                WHEN c.pizza_id = 2 THEN 10      -- Vegetarian price
            END AS base_price
    FROM pizza_clean_customer_orders   AS c
    JOIN pizza_clean_runner_orders     AS r
          ON c.order_id = r.order_id
    WHERE r.cancellation IS NULL
),
/* total number of extra toppings (each costs $1) for every order */
extras_per_order AS (
    SELECT  order_id,
            COALESCE(SUM(extras_count),0) AS extra_cnt
    FROM    pizza_get_extras
    GROUP BY order_id
)
/* final revenue calculation */
SELECT 
    SUM(vo.base_price + COALESCE(e.extra_cnt,0)) AS total_income
FROM        valid_orders       AS vo
LEFT  JOIN  extras_per_order   AS e
       ON   vo.order_id = e.order_id;