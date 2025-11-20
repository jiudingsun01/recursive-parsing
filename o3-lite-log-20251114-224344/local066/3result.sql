WITH delivered_orders AS (
    /* all pizzas that were actually delivered */
    SELECT  c.order_id ,
            c.pizza_id
    FROM    pizza_clean_customer_orders AS c
    JOIN    pizza_clean_runner_orders   AS r
           ON c.order_id = r.order_id
    WHERE   r.cancellation IS NULL
),
/* pull the recipe string for every delivered pizza
   and add a trailing comma to help with splitting    */
initial AS (
    SELECT  o.order_id,
            pr.toppings || ',' AS toppings
    FROM    delivered_orders AS o
    JOIN    pizza_recipes     AS pr
           ON pr.pizza_id = o.pizza_id
),
/* recursively split the comma-separated topping list
   into one row per (order, topping_id)               */
split_toppings AS (
    SELECT
        order_id,
        TRIM(SUBSTR(toppings,1,INSTR(toppings,',')-1)) AS topping_id,
        SUBSTR(toppings,INSTR(toppings,',')+1)         AS rest
    FROM initial
    UNION ALL
    SELECT
        order_id,
        TRIM(SUBSTR(rest,1,INSTR(rest,',')-1)),
        SUBSTR(rest,INSTR(rest,',')+1)
    FROM split_toppings
    WHERE rest IS NOT NULL
      AND LENGTH(rest) > 0
),
/* base toppings for each delivered pizza             */
base_toppings AS (
    SELECT order_id,
           CAST(topping_id AS INTEGER) AS topping_id
    FROM   split_toppings
),
/* remove any toppings the customer excluded          */
filtered_base AS (
    SELECT b.*
    FROM   base_toppings AS b
    LEFT JOIN pizza_get_exclusions AS e
           ON b.order_id   = e.order_id
          AND b.topping_id = e.exclusions
    WHERE  e.order_id IS NULL          -- keep only non-excluded
),
/* count of each topping from the base recipes        */
base_counts AS (
    SELECT topping_id,
           COUNT(*) AS qty
    FROM   filtered_base
    GROUP  BY topping_id
),
/* extras that customers added                        */
extras_expanded AS (
    SELECT order_id,
           extras        AS topping_id,
           extras_count
    FROM   pizza_get_extras
    WHERE  order_id IN (SELECT order_id FROM delivered_orders)
),
/* count of each topping coming from extras           */
extra_counts AS (
    SELECT topping_id,
           SUM(extras_count) AS qty
    FROM   extras_expanded
    GROUP  BY topping_id
),
/* combine base counts and extra counts               */
combined AS (
    SELECT topping_id,
           SUM(qty) AS quantity
    FROM (
        SELECT topping_id, qty FROM base_counts
        UNION ALL
        SELECT topping_id, qty FROM extra_counts
    )
    GROUP BY topping_id
)
/* final result with topping names                    */
SELECT  pt.topping_name  AS ingredient,
        c.quantity
FROM    combined        AS c
JOIN    pizza_toppings  AS pt
       ON pt.topping_id = c.topping_id
ORDER BY pt.topping_name;