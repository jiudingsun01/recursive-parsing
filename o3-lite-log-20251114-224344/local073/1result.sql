WITH RECURSIVE
/*------------------------------------------------------------------
1.  Each pizza order with its base (recipe) topping list
------------------------------------------------------------------*/
orders AS (
    SELECT
        o.rowid                           AS row_id ,
        o.order_id ,
        o.customer_id ,
        CASE WHEN pn.pizza_name = 'Meatlovers' THEN 1 ELSE 2 END
                                            AS pizza_id ,
        pn.pizza_name ,
        pr.toppings                       AS base_toppings ,
        o.exclusions ,
        o.extras ,
        o.order_time
    FROM   pizza_clean_customer_orders o
    JOIN   pizza_names       pn ON o.pizza_id = pn.pizza_id
    JOIN   pizza_recipes     pr ON o.pizza_id = pr.pizza_id
),

/*------------------------------------------------------------------
2.  Split the comma-separated topping lists
------------------------------------------------------------------*/
base_split(order_rowid, topping_id, rest) AS (
    /* anchor */
    SELECT  row_id,
            CAST(trim(substr(base_toppings,1,instr(base_toppings||',',',')-1)) AS INTEGER) ,
            substr(base_toppings||',', instr(base_toppings||',',',')+1)
    FROM   orders
    UNION ALL
    /* recursive */
    SELECT  order_rowid,
            CAST(trim(substr(rest,1,instr(rest,',')-1)) AS INTEGER) ,
            substr(rest, instr(rest,',')+1)
    FROM   base_split
    WHERE  rest <> ''
),

extra_split(order_rowid, topping_id, rest) AS (
    SELECT  row_id,
            CAST(trim(substr(extras,1,instr(extras||',',',')-1)) AS INTEGER) ,
            substr(extras||',', instr(extras||',',',')+1)
    FROM   orders
    WHERE  extras IS NOT NULL
    UNION ALL
    SELECT  order_rowid,
            CAST(trim(substr(rest,1,instr(rest,',')-1)) AS INTEGER) ,
            substr(rest, instr(rest,',')+1)
    FROM   extra_split
    WHERE  rest <> ''
),

excl_split(order_rowid, topping_id, rest) AS (
    SELECT  row_id,
            CAST(trim(substr(exclusions,1,instr(exclusions||',',',')-1)) AS INTEGER) ,
            substr(exclusions||',', instr(exclusions||',',',')+1)
    FROM   orders
    WHERE  exclusions IS NOT NULL
    UNION ALL
    SELECT  order_rowid,
            CAST(trim(substr(rest,1,instr(rest,',')-1)) AS INTEGER) ,
            substr(rest, instr(rest,',')+1)
    FROM   excl_split
    WHERE  rest <> ''
),

/*------------------------------------------------------------------
3.  Count final toppings after removing exclusions and adding extras
------------------------------------------------------------------*/
topping_counts AS (
    SELECT
        s.order_rowid  AS row_id,
        s.topping_id ,
        COUNT(*)       AS copies
    FROM (
        SELECT order_rowid, topping_id FROM base_split
        UNION ALL
        SELECT order_rowid, topping_id FROM extra_split
    ) s
    LEFT JOIN excl_split e
           ON e.order_rowid = s.order_rowid
          AND e.topping_id  = s.topping_id
    WHERE e.topping_id IS NULL                    -- remove excluded
    GROUP BY s.order_rowid, s.topping_id
),

/*------------------------------------------------------------------
4.  Translate topping ids to names and mark duplicates
------------------------------------------------------------------*/
named AS (
    SELECT
        tc.row_id ,
        CASE WHEN tc.copies > 1
             THEN '2x ' || pt.topping_name
             ELSE        pt.topping_name
        END                          AS ingredient ,
        CASE WHEN tc.copies > 1 THEN 0 ELSE 1 END AS grp  -- duplicates first
    FROM   topping_counts tc
    JOIN   pizza_toppings pt ON pt.topping_id = tc.topping_id
),

/*------------------------------------------------------------------
5.  Build the ordered comma-separated ingredient list
------------------------------------------------------------------*/
ingredients_per_order AS (
    SELECT
        row_id,
        GROUP_CONCAT(ingredient, ', ') AS ingredient_list
    FROM (
        SELECT row_id, ingredient, grp
        FROM   named
        ORDER  BY row_id, grp, ingredient      -- 2x first, then alpha
    )
    GROUP BY row_id
)

/*------------------------------------------------------------------
6.  Final result
------------------------------------------------------------------*/
SELECT
    o.row_id,
    o.order_id,
    o.customer_id,
    o.pizza_name,
    o.pizza_name || ': ' || ip.ingredient_list AS final_ingredients
FROM   orders o
JOIN   ingredients_per_order ip ON ip.row_id = o.row_id
GROUP  BY o.row_id, o.order_id, o.pizza_name, o.order_time
ORDER  BY o.row_id;