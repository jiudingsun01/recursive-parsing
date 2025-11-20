WITH actor_rental_counts AS (
    /* count how many rentals each actor is associated with */
    SELECT fa.actor_id,
           COUNT(r.rental_id) AS rental_count
    FROM film_actor      AS fa
    JOIN inventory       AS i  ON i.film_id      = fa.film_id
    JOIN rental          AS r  ON r.inventory_id = i.inventory_id
    GROUP BY fa.actor_id
),
top_five_actors AS (
    /* pick the five most-rented actors */
    SELECT actor_id
    FROM actor_rental_counts
    ORDER BY rental_count DESC
    LIMIT 5
),
customers_top_actors AS (
    /* customers who rented at least one film featuring any of the top five actors */
    SELECT DISTINCT r.customer_id
    FROM rental     AS r
    JOIN inventory  AS i  ON i.inventory_id = r.inventory_id
    JOIN film_actor AS fa ON fa.film_id      = i.film_id
    WHERE fa.actor_id IN (SELECT actor_id FROM top_five_actors)
),
total_customers AS (
    SELECT COUNT(*) AS total_cnt
    FROM customer
)
SELECT 
    ROUND(
        (SELECT COUNT(*) FROM customers_top_actors) * 100.0 /
        (SELECT total_cnt   FROM total_customers),
        4
    ) AS pct_customers_renting_top5_actors;