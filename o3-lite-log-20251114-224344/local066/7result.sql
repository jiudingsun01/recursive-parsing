WITH delivered_orders AS (
    -- only the pizzas that were actually delivered (not cancelled)
    SELECT c.order_id,
           c.pizza_id
    FROM   pizza_clean_customer_orders AS c
    JOIN   pizza_clean_runner_orders   AS r
           ON r.order_id = c.order_id
    WHERE  r.cancellation IS NULL
),
-- add the comma-separated toppings lists for every delivered pizza
orders_with_toppings AS (
    SELECT d.order_id,
           pr.toppings
    FROM   delivered_orders AS d
    JOIN   pizza_recipes   AS pr
           ON pr.pizza_id = d.pizza_id
),
-- split each comma-separated toppings list into individual topping_ids
split_toppings AS (
    -- first slice from the whole string
    SELECT
        order_id,
        CAST(SUBSTR(toppings || ',', 1,
                    INSTR(toppings || ',', ',') - 1) AS INTEGER) AS topping_id,
        SUBSTR(toppings || ',', INSTR(toppings || ',', ',') + 1) AS rest
    FROM orders_with_toppings
    UNION ALL
    -- recursively slice the remaining part
    SELECT
        order_id,
        CAST(SUBSTR(rest, 1,
                    INSTR(rest, ',') - 1) AS INTEGER)             AS topping_id,
        SUBSTR(rest, INSTR(rest, ',') + 1)                       AS rest
    FROM split_toppings
    WHERE rest <> ''
)
-- aggregate to get total quantity of each ingredient used
SELECT
    pt.topping_name  AS ingredient,
    COUNT(*)         AS quantity
FROM   split_toppings AS st
JOIN   pizza_toppings AS pt
       ON pt.topping_id = st.topping_id
GROUP  BY pt.topping_name
ORDER  BY pt.topping_name;