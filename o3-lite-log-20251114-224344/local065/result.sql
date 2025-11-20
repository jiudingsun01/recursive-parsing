WITH valid_orders AS (
    -- keep only delivered (non-cancelled) orders
    SELECT order_id
    FROM pizza_clean_runner_orders
    WHERE cancellation IS NULL
),
orders_base AS (
    -- orders that were actually delivered
    SELECT o.order_id,
           o.pizza_id
    FROM pizza_clean_customer_orders o
    JOIN valid_orders v
      ON v.order_id = o.order_id
),
extras_per_order AS (
    -- number of extra toppings for every order
    SELECT order_id,
           SUM(extras_count) AS extras_total
    FROM pizza_get_extras
    GROUP BY order_id
),
revenue_per_order AS (
    -- work out revenue for each order
    SELECT ob.order_id,
           CASE
               WHEN pn.pizza_name = 'Meatlovers'  THEN 12   -- Meat Lovers price
               WHEN pn.pizza_name = 'Vegetarian'  THEN 10   -- Vegetarian price
           END                             AS base_price,
           COALESCE(epo.extras_total, 0)   AS extras_cnt
    FROM orders_base ob
    JOIN pizza_names pn
      ON pn.pizza_id = ob.pizza_id
    LEFT JOIN extras_per_order epo
      ON epo.order_id = ob.order_id
)
-- total income earned
SELECT SUM(base_price + extras_cnt) AS total_income
FROM revenue_per_order;