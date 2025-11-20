WITH rental_actor AS (
    SELECT r.customer_id,
           fa.actor_id
    FROM rental AS r
    JOIN inventory AS i   ON i.inventory_id = r.inventory_id
    JOIN film_actor AS fa ON fa.film_id     = i.film_id
),
top_actors AS (
    SELECT actor_id
    FROM rental_actor
    GROUP BY actor_id
    ORDER BY COUNT(*) DESC
    LIMIT 5
),
customers_top AS (
    SELECT DISTINCT customer_id
    FROM rental_actor
    WHERE actor_id IN (SELECT actor_id FROM top_actors)
),
counts AS (
    SELECT 
        (SELECT COUNT(*) FROM customers_top) AS top_customers,
        (SELECT COUNT(*) FROM customer)      AS total_customers
)
SELECT 
    ROUND( (top_customers * 100.0) / total_customers , 4 ) AS percentage_of_customers_rented_top5_actors
FROM counts;