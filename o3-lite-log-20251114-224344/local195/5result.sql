WITH actor_rentals AS (
    SELECT fa.actor_id,
           COUNT(r.rental_id) AS rental_count
    FROM film_actor fa
    JOIN inventory i   ON i.film_id      = fa.film_id
    JOIN rental   r    ON r.inventory_id = i.inventory_id
    GROUP BY fa.actor_id
),
top_5_actors AS (
    SELECT actor_id
    FROM actor_rentals
    ORDER BY rental_count DESC
    LIMIT 5
),
customers_with_top_actors AS (
    SELECT DISTINCT r.customer_id
    FROM rental r
    JOIN inventory  i  ON i.inventory_id = r.inventory_id
    JOIN film_actor fa ON fa.film_id     = i.film_id
    WHERE fa.actor_id IN (SELECT actor_id FROM top_5_actors)
),
total_customers AS (
    SELECT COUNT(DISTINCT customer_id) AS total_cnt
    FROM customer
)
SELECT ROUND(
           (SELECT COUNT(*) FROM customers_with_top_actors) * 100.0 /
           (SELECT total_cnt FROM total_customers), 
           4
       ) AS percentage_of_customers;