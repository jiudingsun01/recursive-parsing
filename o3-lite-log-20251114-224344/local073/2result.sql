WITH
-- 1. base orders (+rowid for required output)
orders AS (
    SELECT
        o.rowid AS row_id,
        o.order_id,
        o.customer_id,
        o.pizza_id,
        o.order_time
    FROM pizza_customer_orders AS o
),

-- 2. explode the standard recipe toppings for every order
recipe_toppings AS (
    SELECT
        o.order_id,
        CAST(j.value AS INTEGER) AS topping_id
    FROM orders            AS o
    JOIN pizza_recipes     AS r  ON r.pizza_id = o.pizza_id
    JOIN json_each('[' || r.toppings || ']') AS j
),

-- 3. toppings to exclude
excluded AS (
    SELECT
        order_id,
        exclusions AS topping_id
    FROM pizza_get_exclusions
    GROUP BY order_id, topping_id
),

-- 4. extra toppings (can appear more than once)
extras AS (
    SELECT
        order_id,
        extras AS topping_id,
        SUM(extras_count) AS extra_cnt
    FROM pizza_get_extras
    GROUP BY order_id, topping_id
),

-- 5. merge standard (minus exclusions) and extras
all_toppings AS (
    -- standard toppings (1× each) that are NOT excluded
    SELECT
        rt.order_id,
        rt.topping_id,
        1 AS cnt
    FROM recipe_toppings rt
    LEFT JOIN excluded e
           ON e.order_id   = rt.order_id
          AND e.topping_id = rt.topping_id
    WHERE e.topping_id IS NULL

    UNION ALL

    -- extra toppings (could be >1)
    SELECT
        order_id,
        topping_id,
        extra_cnt
    FROM extras
),

-- 6. total count per topping per order
topping_counts AS (
    SELECT
        order_id,
        topping_id,
        SUM(cnt) AS total_cnt
    FROM all_toppings
    GROUP BY order_id, topping_id
),

-- 7. build display text for every (order, topping)
ingredients_expanded AS (
    SELECT
        tc.order_id,
        CASE
            WHEN tc.total_cnt > 1 THEN '2x ' || pt.topping_name
            ELSE pt.topping_name
        END AS ingredient,
        CASE WHEN tc.total_cnt > 1 THEN 0 ELSE 1 END AS dup_flag,
        pt.topping_name AS alpha_name
    FROM topping_counts tc
    JOIN pizza_toppings pt
         ON pt.topping_id = tc.topping_id
),

-- 8. order ingredients and concatenate into one string
ingredient_list AS (
    SELECT
        order_id,
        GROUP_CONCAT(ingredient, ', ') AS ingredients
    FROM (
        SELECT
            order_id,
            ingredient
        FROM ingredients_expanded
        ORDER BY order_id, dup_flag, alpha_name
    )
    GROUP BY order_id
)

-- 9. final output
SELECT
    o.row_id,
    o.order_id,
    o.customer_id,
    pn.pizza_name,
    pn.pizza_name || ': ' || il.ingredients AS final_set_of_ingredients
FROM orders          AS o
JOIN pizza_names     AS pn ON pn.pizza_id = o.pizza_id
JOIN ingredient_list AS il ON il.order_id = o.order_id
GROUP BY
    o.row_id,
    o.order_id,
    pn.pizza_name,
    o.order_time
ORDER BY
    o.row_id;