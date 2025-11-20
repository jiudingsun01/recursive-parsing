WITH base_orders AS (
    /* 1.  bring every order once and give every pizza a fixed id               */
    SELECT 
        rowid                                           AS row_id,
        order_id,
        customer_id,
        /* task rule : 1 = Meatlovers, everything else = 2 (Vegetarian)        */
        CASE WHEN pizza_id = 1 THEN 1 ELSE 2 END        AS pizza_id,
        exclusions,
        extras,
        order_time
    FROM pizza_clean_customer_orders
),
topping_matrix AS (
    /* 2.  cross every order with every possible topping                        */
    SELECT 
        bo.row_id,
        bo.order_id,
        bo.customer_id,
        bo.pizza_id,
        bo.order_time,
        pt.topping_id,
        pt.topping_name,

        /* how many times this topping is on the STANDARD recipe?              */
        CASE
            WHEN instr(','||pr.toppings||',', ','||pt.topping_id||',')>0 
            THEN 1 ELSE 0 
        END                                         AS std_qty,

        /* how many times was it requested as EXTRA? (0/1 – at most once here) */
        CASE
            WHEN bo.extras IS NOT NULL
             AND instr(','||bo.extras||',', ','||pt.topping_id||',')>0 
            THEN 1 ELSE 0 
        END                                         AS extra_qty,

        /* was it EXCLUDED?                                                    */
        CASE
            WHEN bo.exclusions IS NOT NULL
             AND instr(','||bo.exclusions||',', ','||pt.topping_id||',')>0 
            THEN 1 ELSE 0 
        END                                         AS is_excluded
    FROM base_orders            bo
    JOIN pizza_recipes          pr  ON pr.pizza_id = bo.pizza_id
    CROSS JOIN pizza_toppings   pt
),
final_qty AS (
    /* 3.  final quantity per topping after applying exclusions & extras        */
    SELECT
        row_id,
        order_id,
        customer_id,
        pizza_id,
        order_time,
        topping_name,
        CASE WHEN is_excluded = 1 
             THEN 0                                    -- totally removed
             ELSE std_qty + extra_qty                  -- keep / add extras
        END                         AS qty
    FROM   topping_matrix
),
ordered_items AS (
    /* 4.  build printable strings + ordering flags                             */
    SELECT
        fq.row_id, fq.order_id, fq.customer_id, fq.pizza_id, fq.order_time,
        CASE 
            WHEN fq.qty > 1 THEN fq.qty || 'x ' || fq.topping_name
            ELSE fq.topping_name
        END                                                   AS item_text,
        CASE WHEN fq.qty > 1 THEN 0 ELSE 1 END                AS grp_flag,
        fq.topping_name
    FROM final_qty fq
    WHERE fq.qty > 0
),
ingredients_concat AS (
    /* 5.  concatenate items – duplicates first (grp_flag=0) then alphabetic    */
    SELECT
        oi.row_id,
        group_concat(oi.item_text, ', ') AS ingredient_list
    FROM (
        SELECT 
            row_id, item_text, grp_flag, topping_name
        FROM ordered_items
        ORDER BY 
            row_id,          -- make rows for the same order consecutive
            grp_flag,        -- 0 (=multiple) first, 1 (=single) afterwards
            topping_name     -- alphabetical inside each block
    ) AS oi
    GROUP BY oi.row_id
)
/* 6.  final presentation                                                       */
SELECT 
    bo.row_id      AS "row ID",
    bo.order_id    AS "order ID",
    bo.customer_id,
    pn.pizza_name,
    pn.pizza_name || ': ' || ic.ingredient_list   AS ingredients
FROM       base_orders           bo
JOIN       pizza_names           pn  ON pn.pizza_id = bo.pizza_id
JOIN       ingredients_concat    ic  ON ic.row_id  = bo.row_id
GROUP BY   bo.row_id, bo.order_id, bo.customer_id, pn.pizza_name, bo.order_time
ORDER BY   bo.row_id;