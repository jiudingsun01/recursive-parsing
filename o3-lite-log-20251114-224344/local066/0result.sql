WITH delivered_orders AS (
    -- only orders that were actually delivered (not cancelled)
    SELECT c.order_id,
           c.pizza_id,
           c.exclusions,
           c.extras
    FROM pizza_customer_orders      AS c
    JOIN pizza_runner_orders        AS r
         ON c.order_id = r.order_id
    WHERE r.cancellation IS NULL
),
/* ---------------------------------------------
   explode the comma-separated topping lists
   --------------------------------------------- */
base_toppings AS (          -- toppings coming from the standard pizza recipes
    SELECT d.order_id,
           CAST(j.value AS INTEGER) AS topping_id
    FROM delivered_orders d
    JOIN pizza_recipes pr
         ON d.pizza_id = pr.pizza_id,
         json_each('[' || REPLACE(pr.toppings,' ','') || ']') j
),
exclusion_toppings AS (     -- toppings a customer asked to remove
    SELECT d.order_id,
           CAST(j.value AS INTEGER) AS topping_id
    FROM delivered_orders d,
         json_each('[' || REPLACE(COALESCE(d.exclusions,''),' ','') || ']') j
    WHERE j.value <> ''
),
extra_toppings AS (         -- additional toppings a customer asked to add
    SELECT d.order_id,
           CAST(j.value AS INTEGER) AS topping_id
    FROM delivered_orders d,
         json_each('[' || REPLACE(COALESCE(d.extras,''),' ','') || ']') j
    WHERE j.value <> ''
),
/* ---------------------------------------------
   remove exclusions from the base recipe list
   --------------------------------------------- */
base_after_exclusions AS (
    SELECT b.order_id, b.topping_id
    FROM base_toppings b
    LEFT JOIN exclusion_toppings e
           ON b.order_id = e.order_id
          AND b.topping_id = e.topping_id
    WHERE e.topping_id IS NULL          -- keep only those not excluded
),
/* ---------------------------------------------
   combine the kept base toppings with all extras
   --------------------------------------------- */
final_toppings AS (
    SELECT topping_id
    FROM base_after_exclusions
    UNION ALL
    SELECT topping_id
    FROM extra_toppings
)
/* ---------------------------------------------
   aggregate the total quantity for each topping
   --------------------------------------------- */
SELECT pt.topping_name  AS ingredient_name,
       COUNT(*)         AS quantity
FROM   final_toppings f
JOIN   pizza_toppings pt
       ON f.topping_id = pt.topping_id
GROUP  BY pt.topping_name
ORDER  BY pt.topping_name;