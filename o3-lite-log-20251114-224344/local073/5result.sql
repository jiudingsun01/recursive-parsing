WITH RECURSIVE
/*──────────────────────────────────────────────────────────────
1. Split the comma-separated “toppings” string in pizza_recipes
   so we have 1 row per (pizza_id , topping_id)
──────────────────────────────────────────────────────────────*/
recipe_split(pizza_id, rest, topping_id) AS (
    /* anchor – whole string (with a trailing comma to simplify parsing) */
    SELECT
        pizza_id,
        trim(toppings) || ','          AS rest,
        NULL                           AS topping_id
    FROM   pizza_recipes

    UNION ALL
    /* recursive – peel off the first value before the next comma        */
    SELECT
        pizza_id,
        substr(rest, instr(rest, ',') + 1)                                            AS rest,
        CAST(trim(substr(rest, 1, instr(rest, ',') - 1)) AS INTEGER)                  AS topping_id
    FROM   recipe_split
    WHERE  rest <> ''
),
recipe_toppings AS (
    SELECT
        pizza_id,
        topping_id,
        1  AS cnt                          -- each recipe topping counts once
    FROM   recipe_split
    WHERE  topping_id IS NOT NULL
),

/*──────────────────────────────────────────────────────────────
2. Base orders (assume pizza_customer_orders has a row_id column)
   – also force the id → name mapping rule in the requirement
──────────────────────────────────────────────────────────────*/
base_orders AS (
    SELECT
        "row_id",
        "order_id",
        "customer_id",
        CASE WHEN "pizza_id" = 1 THEN 1 ELSE 2 END AS pizza_id,
        "order_time"
    FROM   pizza_customer_orders
),

/*──────────────────────────────────────────────────────────────
3. Exclusions and extras parsed tables already supplied
──────────────────────────────────────────────────────────────*/
excl AS (
    SELECT
        row_id,
        order_id,
        exclusions AS topping_id
    FROM   pizza_get_exclusions
),
extra AS (
    SELECT
        row_id,
        order_id,
        extras      AS topping_id,
        extras_count AS cnt
    FROM   pizza_get_extras
),

/*──────────────────────────────────────────────────────────────
4. Recipe toppings per order (remove excluded toppings)
──────────────────────────────────────────────────────────────*/
recipe_per_order AS (
    SELECT
        bo.row_id,
        bo.order_id,
        rt.topping_id,
        rt.cnt
    FROM   base_orders bo
    JOIN   recipe_toppings rt
           ON rt.pizza_id = bo.pizza_id
    LEFT  JOIN excl e
           ON e.row_id   = bo.row_id
          AND e.order_id = bo.order_id
          AND e.topping_id = rt.topping_id
    WHERE  e.topping_id IS NULL               -- excluded items removed
),

/*──────────────────────────────────────────────────────────────
5. Extra toppings per order
──────────────────────────────────────────────────────────────*/
extra_per_order AS (
    SELECT
        row_id,
        order_id,
        topping_id,
        cnt
    FROM   extra
),

/*──────────────────────────────────────────────────────────────
6. Combine recipe + extras and sum quantities
──────────────────────────────────────────────────────────────*/
all_counts AS (
    SELECT row_id, order_id, topping_id, SUM(cnt) AS qty
    FROM (
        SELECT * FROM recipe_per_order
        UNION ALL
        SELECT * FROM extra_per_order
    )
    GROUP BY row_id, order_id, topping_id
),

/*──────────────────────────────────────────────────────────────
7. Convert topping_ids to names, flag duplicates, and
   construct ordered ingredient strings
──────────────────────────────────────────────────────────────*/
ingredient_items AS (
    SELECT
        ac.row_id,
        ac.order_id,
        CASE WHEN ac.qty > 1 THEN 0 ELSE 1 END           AS dup_grp, -- duplicates first
        pt.topping_name,
        CASE WHEN ac.qty > 1
             THEN printf('%dx %s', ac.qty, pt.topping_name)
             ELSE pt.topping_name
        END AS ingredient
    FROM   all_counts ac
    JOIN   pizza_toppings pt
           ON pt.topping_id = ac.topping_id
),
ingredients_per_order AS (
    SELECT
        row_id,
        order_id,
        ( SELECT GROUP_CONCAT(ingredient, ', ')
            FROM ( SELECT ingredient
                     FROM ingredient_items ii
                    WHERE ii.row_id  = i.row_id
                      AND ii.order_id = i.order_id
                    ORDER BY ii.dup_grp, ii.topping_name )
        ) AS ingredient_list
    FROM   ingredient_items i
    GROUP BY row_id, order_id
)

/*──────────────────────────────────────────────────────────────
8. Final output
──────────────────────────────────────────────────────────────*/
SELECT
    bo.row_id,
    bo.order_id,
    bo.customer_id,
    pn.pizza_name,
    pn.pizza_name || ': ' || COALESCE(ipo.ingredient_list, '') AS final_ingredients
FROM   base_orders bo
JOIN   pizza_names pn ON pn.pizza_id = bo.pizza_id
LEFT  JOIN ingredients_per_order ipo
       ON ipo.row_id  = bo.row_id
      AND ipo.order_id = bo.order_id
ORDER BY bo.row_id;