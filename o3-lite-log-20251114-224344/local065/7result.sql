WITH delivered_orders AS (
    /* Orders that were successfully delivered (not cancelled) */
    SELECT c.order_id,
           c.pizza_id
    FROM   pizza_clean_runner_orders AS r
    JOIN   pizza_clean_customer_orders AS c
           ON r.order_id = c.order_id
    WHERE  r.cancellation IS NULL
),
order_extras AS (
    /* Total number of extra toppings per order */
    SELECT   order_id,
             SUM(extras_count) AS total_extras
    FROM     pizza_get_extras
    GROUP BY order_id
),
order_revenue AS (
    /* Revenue per order: base pizza price + $1 for each extra topping */
    SELECT d.order_id,
           CASE d.pizza_id
                WHEN 1 THEN 12   /* Meat Lovers */
                WHEN 2 THEN 10   /* Vegetarian */
           END                                AS base_price,
           COALESCE(oe.total_extras, 0)       AS extras_count
    FROM   delivered_orders d
    LEFT JOIN order_extras oe
           ON d.order_id = oe.order_id
)
SELECT SUM(base_price + extras_count) AS total_income
FROM   order_revenue;