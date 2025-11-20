WITH
/* -------------------------------------------------------------------- */
/* 1.  All customer orders with an extra column that normalises         */
/*     the pizza_id so that                                             */
/*         - 1 = 'Meatlovers'                                           */
/*         - 2 = every other pizza                                      */
orders AS (
    SELECT  cco.order_id,
            cco.customer_id,
            CASE WHEN pn.pizza_name = 'Meatlovers' THEN 1 ELSE 2 END  AS recipe_pizza_id,
            pn.pizza_name,
            cco.order_time
    FROM    pizza_clean_customer_orders AS cco
    JOIN    pizza_names                AS pn  ON pn.pizza_id = cco.pizza_id
),
/* -------------------------------------------------------------------- */
/* 2.  Split the comma-separated topping lists in pizza_recipes into    */
/*     one row per (pizza_id , topping_id).  A small recursive CTE is   */
/*     used because SQLite has no native SPLIT function.                */
recipe_split (pizza_id , topping_id , rest) AS (
      SELECT  pizza_id,
              CAST( TRIM( SUBSTR(toppings ,
                                 1 ,
                                 INSTR(toppings || ',' , ',') - 1) ) AS INTEGER)    AS topping_id,
              TRIM( SUBSTR(toppings || ',' ,
                           INSTR(toppings || ',' , ',') + 1) )                      AS rest
      FROM    pizza_recipes
      UNION ALL
      SELECT  pizza_id,
              CAST( TRIM( CASE
                              WHEN INSTR(rest , ',') = 0
                              THEN rest
                              ELSE SUBSTR(rest , 1 , INSTR(rest , ',') - 1)
                           END ) AS INTEGER),
              TRIM( CASE
                        WHEN INSTR(rest , ',') = 0
                        THEN ''
                        ELSE SUBSTR(rest , INSTR(rest , ',') + 1)
                     END )
      FROM    recipe_split
      WHERE   rest <> ''
),
standard_toppings AS (
    /* every standard topping counts once */
    SELECT  o.order_id ,
            rs.topping_id ,
            1 AS cnt
    FROM    orders o
    JOIN    recipe_split rs
           ON rs.pizza_id = o.recipe_pizza_id
),
/* -------------------------------------------------------------------- */
/* 3.  Extras and exclusions that the customer asked for                */
extras AS (
    SELECT  order_id ,
            extras      AS topping_id ,
            extras_count AS cnt
    FROM    pizza_get_extras
),
exclusions AS (
    SELECT  order_id ,
            exclusions  AS topping_id
    FROM    pizza_get_exclusions
),
/* -------------------------------------------------------------------- */
/* 4.  Combine standard toppings with extras, then remove any toppings  */
/*     that were excluded                                               */
all_toppings AS (
    SELECT order_id, topping_id, cnt FROM standard_toppings
    UNION ALL
    SELECT order_id, topping_id, cnt FROM extras
),
kept_toppings AS (
    SELECT  at.order_id,
            at.topping_id,
            SUM(at.cnt) AS total_cnt
    FROM    all_toppings  at
    LEFT JOIN exclusions  ex
           ON ex.order_id  = at.order_id
          AND ex.topping_id = at.topping_id
    WHERE   ex.topping_id IS NULL          -- drop excluded toppings
    GROUP BY at.order_id, at.topping_id
),
/* -------------------------------------------------------------------- */
/* 5.  Build the ordered ingredient strings                             */
ordered_ings AS (
    /* add flags so that duplicated items (cnt>1) come first            */
    SELECT  kt.order_id,
            CASE WHEN kt.total_cnt>1
                 THEN 0                      -- duplicates first
                 ELSE 1
            END                             AS grp,
            CASE WHEN kt.total_cnt>1
                 THEN '2x '||pt.topping_name
                 ELSE pt.topping_name
            END                             AS ingredient,
            pt.topping_name                 AS alpha_sort
    FROM    kept_toppings  kt
    JOIN    pizza_toppings pt
           ON pt.topping_id = kt.topping_id
),
ingredients_per_order AS (
    SELECT  order_id,
            GROUP_CONCAT(ingredient, ', ') AS ingredients
    FROM   (
            SELECT  *
            FROM    ordered_ings
            ORDER BY order_id, grp, alpha_sort      -- duplicates first, then alphabetical
           )
    GROUP BY order_id
),
/* -------------------------------------------------------------------- */
/* 6.  Work out the row_id for every order (may come from extras or     */
/*     exclusions tables).  If an order appears in both tables they     */
/*     share the same row_id, so pick the smallest just in case.        */
row_ids AS (
    SELECT  cco.order_id,
            MIN( COALESCE(pe.row_id , px.row_id) ) AS row_id
    FROM    pizza_clean_customer_orders cco
    LEFT JOIN pizza_get_extras      pe ON pe.order_id = cco.order_id
    LEFT JOIN pizza_get_exclusions  px ON px.order_id = cco.order_id
    GROUP BY cco.order_id
)
/* -------------------------------------------------------------------- */
/* 7.  Final output                                                     */
SELECT  ri.row_id                       AS row_id ,
        o.order_id ,
        o.customer_id ,
        o.pizza_name ,
        o.pizza_name || ': ' || ip.ingredients  AS final_ingredients
FROM    orders                 o
JOIN    ingredients_per_order  ip  ON ip.order_id = o.order_id
JOIN    row_ids                ri  ON ri.order_id = o.order_id
GROUP BY ri.row_id , o.order_id , o.pizza_name , o.order_time , o.customer_id
ORDER BY ri.row_id ASC;