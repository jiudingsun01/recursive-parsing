WITH delivered_orders AS (          -- only the pizzas that were actually delivered
    SELECT c.order_id ,
           c.pizza_id
    FROM   pizza_clean_customer_orders  AS c
    JOIN   pizza_clean_runner_orders    AS r
           ON c.order_id = r.order_id
    WHERE  r.cancellation IS NULL
),
-----------------------------------------------------------------
-- split every recipe-topping into one row per topping
-----------------------------------------------------------------
recipe_strings AS (
    SELECT d.order_id ,
           pr.toppings
    FROM   delivered_orders d
    JOIN   pizza_recipes   pr
           ON d.pizza_id = pr.pizza_id
),
/* recursive splitter for the comma-separated “toppings” column */
base_toppings(order_id,topping_id,rest) AS (
    SELECT  order_id,
            trim(substr(toppings,0,instr(toppings||',',',')))      AS topping_id,
            substr(toppings||',',instr(toppings||',',',')+1)       AS rest
    FROM    recipe_strings
    UNION ALL
    SELECT  order_id,
            trim(substr(rest,0,instr(rest,',')))                   AS topping_id,
            substr(rest,instr(rest,',')+1)                         AS rest
    FROM    base_toppings
    WHERE   rest <> ''
),
base_toppings_clean AS (           -- remove empties & cast to integer
    SELECT order_id,
           CAST(topping_id AS INTEGER) AS topping_id
    FROM   base_toppings
    WHERE  topping_id <> ''
),
-----------------------------------------------------------------
-- extras and exclusions already parsed for us in helper tables
-----------------------------------------------------------------
extras_toppings AS (
    SELECT order_id,
           extras AS topping_id
    FROM   pizza_get_extras
    WHERE  order_id IN (SELECT order_id FROM delivered_orders)
),
exclusions_toppings AS (
    SELECT order_id,
           exclusions AS topping_id
    FROM   pizza_get_exclusions
    WHERE  order_id IN (SELECT order_id FROM delivered_orders)
),
-----------------------------------------------------------------
-- combine base recipe + extras, then subtract exclusions
-----------------------------------------------------------------
all_toppings AS (
    SELECT order_id, topping_id FROM base_toppings_clean
    UNION ALL
    SELECT order_id, topping_id FROM extras_toppings
),
final_toppings AS (
    SELECT  a.order_id,
            a.topping_id
    FROM    all_toppings         AS a
    LEFT JOIN exclusions_toppings AS e
           ON  a.order_id  = e.order_id
           AND a.topping_id = e.topping_id
    WHERE   e.topping_id IS NULL        -- keep only those not excluded
)
-----------------------------------------------------------------
-- total quantity of every ingredient used
-----------------------------------------------------------------
SELECT  pt.topping_name  AS ingredient,
        COUNT(*)         AS quantity
FROM    final_toppings   AS ft
JOIN    pizza_toppings   AS pt
       ON ft.topping_id = pt.topping_id
GROUP BY pt.topping_name
ORDER BY pt.topping_name;