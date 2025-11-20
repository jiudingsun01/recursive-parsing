WITH actor_rental_counts AS (
    SELECT
        fa.actor_id,
        COUNT(r.rental_id) AS rental_count
    FROM film_actor AS fa
    JOIN inventory  AS i ON i.film_id     = fa.film_id
    JOIN rental     AS r ON r.inventory_id = i.inventory_id
    GROUP BY fa.actor_id
),
top_actors AS (
    SELECT actor_id
    FROM actor_rental_counts
    ORDER BY rental_count DESC
    LIMIT 5
),
customers_with_top_actor_rentals AS (
    SELECT DISTINCT r.customer_id
    FROM top_actors  AS ta
    JOIN film_actor  AS fa ON fa.actor_id  = ta.actor_id
    JOIN inventory   AS i  ON i.film_id    = fa.film_id
    JOIN rental      AS r  ON r.inventory_id = i.inventory_id
)
SELECT
    ROUND(
        (SELECT COUNT(*) FROM customers_with_top_actor_rentals) * 100.0 /
        (SELECT COUNT(*) FROM customer),
        4
    ) AS percentage_of_customers_with_top_actor_rentals;