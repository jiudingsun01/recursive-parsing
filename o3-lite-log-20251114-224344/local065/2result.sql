SELECT 
    SUM(t.base_price + COALESCE(e.extras_count, 0)) AS total_income
FROM (
    /* all pizzas that were actually delivered (not cancelled) */
    SELECT 
        c.order_id,
        CASE n.pizza_name
             WHEN 'Meatlovers'  THEN 12      -- price for Meatlovers
             WHEN 'Vegetarian'  THEN 10      -- price for Vegetarian
        END AS base_price
    FROM pizza_clean_customer_orders AS c
    JOIN pizza_names              AS n ON n.pizza_id = c.pizza_id
    JOIN pizza_clean_runner_orders AS r ON r.order_id = c.order_id
    WHERE r.cancellation IS NULL          -- keep only completed deliveries
) AS t
LEFT JOIN pizza_get_extras AS e
       ON e.order_id = t.order_id;        -- add $1 for every extra topping