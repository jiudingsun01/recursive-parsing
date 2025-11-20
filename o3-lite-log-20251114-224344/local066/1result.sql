WITH delivered_orders AS (                 -- only orders that were actually delivered
    SELECT co.order_id ,
           co.pizza_id
    FROM   pizza_clean_runner_orders  cr
    JOIN   pizza_clean_customer_orders co
           ON cr.order_id = co.order_id
    WHERE  cr.cancellation IS NULL
),

recipes AS (                               -- bring the recipe (comma list of toppings) for every delivered order
    SELECT d.order_id,
           pr.toppings || ','  AS topping_list              -- add a trailing comma to ease splitting
    FROM   delivered_orders  d
    JOIN   pizza_recipes     pr
           ON pr.pizza_id = d.pizza_id
),

-- recursive split of the comma-separated topping list -------------------------
split_toppings AS (
    /* first element */
    SELECT  order_id,
            CAST( TRIM( SUBSTR(topping_list,
                               1,
                               INSTR(topping_list, ',')-1) ) AS INTEGER)  AS topping_id,
            SUBSTR(topping_list, INSTR(topping_list, ',')+1)              AS rest
    FROM    recipes

    UNION ALL

    /* subsequent elements */
    SELECT  order_id,
            CAST( TRIM( SUBSTR(rest,
                               1,
                               INSTR(rest, ',')-1) ) AS INTEGER)          AS topping_id,
            SUBSTR(rest, INSTR(rest, ',')+1)                              AS rest
    FROM    split_toppings
    WHERE   rest <> ''
),

default_toppings AS (                      -- default toppings count = 1 each
    SELECT order_id,
           topping_id,
           1 AS qty
    FROM   split_toppings
),

exclusions AS (                            -- toppings to be removed
    SELECT order_id,
           exclusions AS topping_id
    FROM   pizza_get_exclusions
    WHERE  order_id IN (SELECT order_id FROM delivered_orders)
),

filtered_defaults AS (                     -- keep default toppings that were NOT excluded
    SELECT dt.order_id,
           dt.topping_id,
           dt.qty
    FROM   default_toppings dt
    LEFT JOIN exclusions e
           ON  dt.order_id  = e.order_id
           AND dt.topping_id = e.topping_id
    WHERE  e.topping_id IS NULL
),

extras AS (                                -- extra toppings with their counts
    SELECT order_id,
           extras        AS topping_id,
           extras_count  AS qty
    FROM   pizza_get_extras
    WHERE  order_id IN (SELECT order_id FROM delivered_orders)
),

all_toppings AS (                          -- union defaults (after exclusions) with extras
    SELECT * FROM filtered_defaults
    UNION ALL
    SELECT * FROM extras
)

-- final aggregation -----------------------------------------------------------
SELECT  pt.topping_name  AS ingredient,
        SUM(a.qty)       AS quantity
FROM    all_toppings a
JOIN    pizza_toppings pt
        ON pt.topping_id = a.topping_id
GROUP BY pt.topping_name
ORDER BY pt.topping_name;