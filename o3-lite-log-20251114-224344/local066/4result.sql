WITH
-- 1. delivered orders only (no cancellations)
deliveries AS (
    SELECT  cco.order_id,
            cco.pizza_id,
            cco.exclusions,
            cco.extras
    FROM    pizza_clean_customer_orders AS cco
    JOIN    pizza_clean_runner_orders AS cro
            ON cco.order_id = cro.order_id
    WHERE   cro.cancellation IS NULL
),

/* ---------- recipe toppings (base) ---------- */
order_recipes AS (
    SELECT  d.order_id,
            pr.toppings
    FROM    deliveries d
    JOIN    pizza_recipes pr
            ON d.pizza_id = pr.pizza_id
),
base_toppings(order_id , topping_id , rest) AS (
    SELECT  order_id,
            trim(substr(toppings,1, instr(toppings||',',',')-1)),
            substr(toppings||',', instr(toppings||',',',')+1)
    FROM    order_recipes
    UNION ALL
    SELECT  order_id,
            trim(substr(rest,1, instr(rest,',')-1)),
            substr(rest, instr(rest,',')+1)
    FROM    base_toppings
    WHERE   rest <> ''
),

/* ---------- exclusions ---------- */
excl_raw AS (
    SELECT  order_id, exclusions
    FROM    deliveries
    WHERE   exclusions IS NOT NULL AND exclusions <> ''
),
excl_toppings(order_id , topping_id , rest) AS (
    SELECT  order_id,
            trim(substr(exclusions,1, instr(exclusions||',',',')-1)),
            substr(exclusions||',', instr(exclusions||',',',')+1)
    FROM    excl_raw
    UNION ALL
    SELECT  order_id,
            trim(substr(rest,1, instr(rest,',')-1)),
            substr(rest, instr(rest,',')+1)
    FROM    excl_toppings
    WHERE   rest <> ''
),

/* ---------- extras ---------- */
extra_raw AS (
    SELECT  order_id, extras
    FROM    deliveries
    WHERE   extras IS NOT NULL AND extras <> ''
),
extra_toppings(order_id , topping_id , rest) AS (
    SELECT  order_id,
            trim(substr(extras,1, instr(extras||',',',')-1)),
            substr(extras||',', instr(extras||',',',')+1)
    FROM    extra_raw
    UNION ALL
    SELECT  order_id,
            trim(substr(rest,1, instr(rest,',')-1)),
            substr(rest, instr(rest,',')+1)
    FROM    extra_toppings
    WHERE   rest <> ''
),

/* ---------- base toppings after removing exclusions ---------- */
base_after_excl AS (
    SELECT  CAST(bt.topping_id AS INTEGER) AS topping_id
    FROM    base_toppings bt
    WHERE   bt.topping_id <> ''
      AND NOT EXISTS (
            SELECT 1
            FROM   excl_toppings et
            WHERE  et.order_id = bt.order_id
              AND  et.topping_id <> ''
              AND  CAST(et.topping_id AS INTEGER) = CAST(bt.topping_id AS INTEGER)
      )
),

/* ---------- keep extras (duplicates count) ---------- */
extras AS (
    SELECT  CAST(topping_id AS INTEGER) AS topping_id
    FROM    extra_toppings
    WHERE   topping_id <> ''
),

/* ---------- all toppings actually used ---------- */
final_toppings AS (
    SELECT * FROM base_after_excl
    UNION ALL
    SELECT * FROM extras
)

SELECT  pt.topping_name   AS ingredient,
        COUNT(*)          AS quantity
FROM    final_toppings ft
JOIN    pizza_toppings pt
        ON pt.topping_id = ft.topping_id
GROUP BY pt.topping_name
ORDER BY pt.topping_name;