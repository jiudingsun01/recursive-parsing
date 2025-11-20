WITH
/* ----------------------------------------------------------------------
1.  All orders together with an explicit row-id and the pizza name
------------------------------------------------------------------------*/
orders AS (
    SELECT
        o.rowid      AS row_id,          -- explicit row id of the record
        o.order_id,
        o.customer_id,
        o.order_time,
        o.pizza_id,
        CASE                                     -- assign pizza names
             WHEN o.pizza_id = 1 THEN 'Meatlovers'
             ELSE 'Vegetarian'
        END           AS pizza_name
    FROM pizza_customer_orders AS o
),

/* ----------------------------------------------------------------------
2.  Explode the comma-separated list of recipe toppings into one row
    per (order, topping).  Each recipe topping contributes a count = 1
------------------------------------------------------------------------*/
recipe_split AS (
    /* first element */
    SELECT
        o.order_id,
        TRIM(SUBSTR(r.toppings,1,INSTR(r.toppings||',',',')-1)) AS topping_id,
        SUBSTR(r.toppings||',',INSTR(r.toppings||',',',')+1)    AS rest
    FROM orders            AS o
    JOIN pizza_recipes     AS r  ON r.pizza_id = o.pizza_id

    UNION ALL                       -- recurse through the remaining part
    SELECT
        order_id,
        TRIM(SUBSTR(rest,1,INSTR(rest,',')-1)),
        SUBSTR(rest,INSTR(rest,',')+1)
    FROM recipe_split
    WHERE rest <> ''
),

base_toppings AS (      -- standard toppings (count = 1)
    SELECT order_id,
           CAST(topping_id AS INTEGER) AS topping_id,
           1 AS cnt
    FROM recipe_split
),

/* ----------------------------------------------------------------------
3.  Extras (+) and Exclusions (-)
------------------------------------------------------------------------*/
exclusions AS (
    SELECT
        order_id,
        exclusions       AS topping_id,
        -total_exclusions AS cnt          -- subtract from the pizza
    FROM pizza_get_exclusions
),

extras AS (
    SELECT
        order_id,
        extras           AS topping_id,
        extras_count     AS cnt           -- add to the pizza
    FROM pizza_get_extras
),

/* ----------------------------------------------------------------------
4.  Combine everything and work out the final count of every topping
------------------------------------------------------------------------*/
all_changes AS (
    SELECT * FROM base_toppings
    UNION ALL
    SELECT * FROM exclusions
    UNION ALL
    SELECT * FROM extras
),

final_counts AS (
    SELECT
        order_id,
        topping_id,
        SUM(cnt) AS cnt
    FROM all_changes
    GROUP BY order_id, topping_id
    HAVING SUM(cnt) > 0                 -- keep only toppings that remain
),

/* ----------------------------------------------------------------------
5.  Bring in topping names
------------------------------------------------------------------------*/
named AS (
    SELECT
        f.order_id,
        t.topping_name,
        f.cnt
    FROM final_counts AS f
    JOIN pizza_toppings AS t
         ON t.topping_id = f.topping_id
),

/* ----------------------------------------------------------------------
6.  Build two ordered, comma-separated lists per order:
      • duplicates (cnt > 1)   --> prefix with '2x', listed first
      • singles    (cnt = 1)   --> listed afterwards
------------------------------------------------------------------------*/
dups AS (
    SELECT
        order_id,
        GROUP_CONCAT('2x '||topping_name, ', ') AS dup_list
    FROM (
        SELECT order_id, topping_name
        FROM named
        WHERE cnt > 1
        ORDER BY topping_name
    )
    GROUP BY order_id
),

singles AS (
    SELECT
        order_id,
        GROUP_CONCAT(topping_name, ', ') AS single_list
    FROM (
        SELECT order_id, topping_name
        FROM named
        WHERE cnt = 1
        ORDER BY topping_name
    )
    GROUP BY order_id
),

/* ----------------------------------------------------------------------
7.  Glue the duplicate-list and single-list together
------------------------------------------------------------------------*/
ingredients AS (
    SELECT
        o.row_id,
        o.order_id,
        o.customer_id,
        o.pizza_name,
        CASE
            WHEN d.dup_list IS NOT NULL AND s.single_list IS NOT NULL
                 THEN d.dup_list || ', ' || s.single_list
            WHEN d.dup_list IS NOT NULL THEN d.dup_list
            ELSE s.single_list
        END AS ingredient_list
    FROM orders  AS o
    LEFT JOIN dups    AS d ON d.order_id = o.order_id
    LEFT JOIN singles AS s ON s.order_id = o.order_id
)

/* ----------------------------------------------------------------------
8.  Final required output
------------------------------------------------------------------------*/
SELECT
    row_id,
    order_id,
    customer_id,
    pizza_name,
    pizza_name || ': ' || ingredient_list AS final_set_of_ingredients
FROM ingredients
GROUP BY row_id, order_id, pizza_name, ingredient_list   -- one row / order
ORDER BY row_id ASC;