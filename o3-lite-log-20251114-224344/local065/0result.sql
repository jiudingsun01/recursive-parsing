WITH delivered_orders AS (          -- orders that were actually delivered
    SELECT DISTINCT order_id
    FROM pizza_clean_runner_orders
    WHERE cancellation IS NULL
),

orders AS (                         -- pizzas that were part of delivered orders
    SELECT c.order_id,
           c.pizza_id
    FROM   pizza_clean_customer_orders  AS c
    JOIN   delivered_orders            USING (order_id)
),

base_prices AS (                    -- hard-coded menu prices
    SELECT 1 AS pizza_id, 12 AS base_price   -- Meat Lovers
    UNION ALL
    SELECT 2,              10                -- Vegetarian
),

extras_per_order AS (               -- total number of charged extras for each order
    SELECT  order_id,
            COALESCE(SUM(extras_count),0) AS extra_cnt
    FROM    pizza_get_extras
    GROUP BY order_id
),

order_totals AS (                   -- compute revenue per order
    SELECT  o.order_id,
            bp.base_price,
            COALESCE(e.extra_cnt,0)        AS extra_cnt,
            bp.base_price + COALESCE(e.extra_cnt,0) * 1.0  AS order_revenue
    FROM    orders o
    JOIN    base_prices bp ON bp.pizza_id = o.pizza_id
    LEFT JOIN extras_per_order e ON e.order_id = o.order_id
)

SELECT ROUND(SUM(order_revenue), 4) AS total_income
FROM   order_totals;