WITH valid_orders AS (
    /* keep only orders that were delivered (i.e., not cancelled) */
    SELECT pr.order_id,
           pc.pizza_id
    FROM   pizza_runner_orders  pr
           JOIN pizza_customer_orders pc
             ON pr.order_id = pc.order_id
    WHERE  pr.cancellation IS NULL 
           OR TRIM(pr.cancellation) = ''
),
extras_per_order AS (
    /* total number of chargeable extra toppings per order */
    SELECT order_id,
           SUM(extras_count) AS extras_cnt
    FROM   pizza_get_extras
    GROUP  BY order_id
)
SELECT ROUND(
       SUM(                             -- grand total revenue
           CASE vo.pizza_id              -- base pizza price
                WHEN 1 THEN 12           -- Meat Lovers
                WHEN 2 THEN 10           -- Vegetarian
           END
           + COALESCE(epo.extras_cnt,0)  -- $1 per extra topping
       ), 2)   AS total_income
FROM       valid_orders      vo
LEFT JOIN  extras_per_order  epo
       ON  vo.order_id = epo.order_id;