SELECT 
    SUM(order_total) AS total_income
FROM (
    /* 1.  Get every non-cancelled order for Meat Lovers and Vegetarian pizzas   */
    SELECT
        cco.order_id,
        /* base price for the pizza */
        CASE pn.pizza_name
            WHEN 'Meatlovers'  THEN 12      -- Meat Lovers price
            WHEN 'Vegetarian'  THEN 10      -- Vegetarian price
        END
        /* add $1 for every extra topping (if any) */
        + COALESCE(e.extra_cnt,0)  AS order_total
    FROM pizza_clean_customer_orders  AS cco
    JOIN pizza_clean_runner_orders    AS cro  ON cco.order_id = cro.order_id
    JOIN pizza_names                  AS pn   ON cco.pizza_id  = pn.pizza_id
    /* total number of extra toppings per order */
    LEFT JOIN (
        SELECT order_id, SUM(extras_count) AS extra_cnt
        FROM pizza_get_extras
        GROUP BY order_id
    ) AS e ON cco.order_id = e.order_id
    /* keep only delivered (not cancelled) orders */
    WHERE cro.cancellation IS NULL
      AND pn.pizza_name IN ('Meatlovers','Vegetarian')
) ;