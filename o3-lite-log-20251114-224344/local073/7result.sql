WITH RECURSIVE
/* 1. Pick one row_id (if any) for every order                      */
row_ids AS (
    SELECT order_id,
           MIN(row_id) AS row_id
    FROM (
          SELECT order_id , row_id FROM pizza_get_extras
          UNION ALL
          SELECT order_id , row_id FROM pizza_get_exclusions
    )
    GROUP BY order_id
),
/* 2. Base order details joined to pizza names and recipes          */
base_orders AS (
    SELECT  o.order_id,
            o.customer_id,
            o.order_time,
            COALESCE(r.row_id , o.order_id)              AS row_id,
            pn.pizza_name,
            pr.toppings                                  AS recipe_toppings
    FROM    pizza_clean_customer_orders o
    JOIN    pizza_names        pn
           ON pn.pizza_id = CASE WHEN o.pizza_id = 1 THEN 1 ELSE 2 END
    JOIN    pizza_recipes      pr ON pr.pizza_id = o.pizza_id
    LEFT JOIN row_ids          r  ON r.order_id = o.order_id
),
/* 3. Split the comma-separated recipe toppings into individual rows */
recipe_split(order_id, topping_id, rest) AS (
      SELECT  bo.order_id,
              CAST( TRIM(substr(bo.recipe_toppings||',',1,
                        instr(bo.recipe_toppings||',',',')-1)) AS INTEGER ),
              substr(bo.recipe_toppings||',',
                     instr(bo.recipe_toppings||',',',')+1)
      FROM    base_orders bo
  UNION ALL
      SELECT  order_id,
              CAST( TRIM(substr(rest,1,instr(rest,',')-1)) AS INTEGER ),
              substr(rest, instr(rest,',')+1)
      FROM    recipe_split
      WHERE   rest <> ''
),
/* 4. Counts from the standard recipe                               */
base_cnt AS (
    SELECT  order_id,
            topping_id,
            COUNT(*) AS base_cnt
    FROM    recipe_split
    GROUP BY order_id, topping_id
),
/* 5. Counts from extras                                             */
extra_cnt AS (
    SELECT  order_id,
            extras AS topping_id,
            SUM(extras_count) AS extra_cnt
    FROM    pizza_get_extras
    GROUP BY order_id, extras
),
/* 6. Counts from exclusions                                         */
excl_cnt AS (
    SELECT  order_id,
            exclusions AS topping_id,
            SUM(total_exclusions) AS excl_cnt
    FROM    pizza_get_exclusions
    GROUP BY order_id, exclusions
),
/* 7. All (order, topping) combinations appearing anywhere           */
all_tops AS (
    SELECT order_id, topping_id FROM base_cnt
    UNION
    SELECT order_id, topping_id FROM extra_cnt
    UNION
    SELECT order_id, topping_id FROM excl_cnt
),
/* 8. Final quantity of every topping after applying rules           */
topping_totals AS (
    SELECT  at.order_id,
            at.topping_id,
            /* base - excluded + extras (not below zero) */
            MAX( (COALESCE(b.base_cnt,0) - COALESCE(x.excl_cnt,0) + COALESCE(e.extra_cnt,0)), 0) AS total_cnt
    FROM    all_tops at
    LEFT JOIN base_cnt b ON b.order_id = at.order_id AND b.topping_id = at.topping_id
    LEFT JOIN excl_cnt x ON x.order_id = at.order_id AND x.topping_id = at.topping_id
    LEFT JOIN extra_cnt e ON e.order_id = at.order_id AND e.topping_id = at.topping_id
    GROUP BY at.order_id, at.topping_id
    HAVING total_cnt > 0
),
/* 9. Convert counts to printable words and set ordering groups      */
topping_words AS (
    SELECT  tt.order_id,
            CASE WHEN tt.total_cnt > 1
                 THEN '2x ' || pt.topping_name
                 ELSE pt.topping_name
            END                                    AS word,
            CASE WHEN tt.total_cnt > 1 THEN 0 ELSE 1 END AS grp,
            pt.topping_name                       AS sort_name
    FROM    topping_totals tt
    JOIN    pizza_toppings pt ON pt.topping_id = tt.topping_id
),
/* 10. Concatenate toppings per order: duplicates first, then others */
ingredients_str AS (
    SELECT  order_id,
            GROUP_CONCAT(word, ', ') AS ingredient_list
    FROM   (
            SELECT order_id, word
            FROM   topping_words
            ORDER  BY order_id, grp, sort_name
           )
    GROUP BY order_id
),
/* 11. Assemble final result                                         */
final_rows AS (
    SELECT  bo.row_id,
            bo.order_id,
            bo.customer_id,
            bo.pizza_name || ': ' || ing.ingredient_list AS final_ingredients,
            bo.pizza_name,
            bo.order_time
    FROM    base_orders bo
    JOIN    ingredients_str ing ON ing.order_id = bo.order_id
)
SELECT  row_id,
        order_id,
        customer_id,
        final_ingredients
FROM    final_rows
GROUP BY row_id, order_id, pizza_name, order_time
ORDER BY row_id;