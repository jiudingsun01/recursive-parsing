WITH delivered AS (
    /* 1. Only keep pizzas that were actually delivered (no cancellation) */
    SELECT co.order_id,
           co.pizza_id
    FROM   pizza_clean_customer_orders  AS co
    JOIN   pizza_clean_runner_orders    AS ro
           ON ro.order_id = co.order_id
    WHERE  ro.cancellation IS NULL
),
recipes AS (
    /* 2. Attach the toppings list for every delivered pizza */
    SELECT d.order_id,
           TRIM(pr.toppings) AS toppings
    FROM   delivered       AS d
    JOIN   pizza_recipes   AS pr
           ON pr.pizza_id = d.pizza_id
),
split_toppings AS (
    /* 3. Recursively split the comma-separated toppings string
          into one row per individual topping id               */
    SELECT order_id,
           TRIM(SUBSTR(toppings, 1, INSTR(toppings || ',', ',') - 1)) AS topping_id,
           SUBSTR(toppings || ',', INSTR(toppings || ',', ',') + 1)   AS rest
    FROM   recipes

    UNION ALL

    SELECT order_id,
           TRIM(SUBSTR(rest, 1, INSTR(rest, ',') - 1))                AS topping_id,
           SUBSTR(rest, INSTR(rest, ',') + 1)                         AS rest
    FROM   split_toppings
    WHERE  rest <> ''
),
all_toppings AS (
    /* 4. Collect every topping id (one per usage) */
    SELECT CAST(topping_id AS INTEGER) AS topping_id
    FROM   split_toppings
    WHERE  topping_id <> ''
)

SELECT pt.topping_name  AS ingredient,
       COUNT(*)         AS quantity
FROM   all_toppings AS at
JOIN   pizza_toppings  AS pt
       ON pt.topping_id = at.topping_id
GROUP  BY pt.topping_name
ORDER  BY pt.topping_name;