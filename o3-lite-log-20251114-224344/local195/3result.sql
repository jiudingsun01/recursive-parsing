WITH actor_rentals AS (
    /* 1. Count how many rentals each actor is involved in */
    SELECT fa.actor_id,
           COUNT(r.rental_id) AS rental_cnt
    FROM film_actor  AS fa
    JOIN inventory   AS i ON i.film_id    = fa.film_id
    JOIN rental      AS r ON r.inventory_id = i.inventory_id
    GROUP BY fa.actor_id
),
top_actors AS (
    /* 2. Pick the five actors with the highest rental counts */
    SELECT actor_id
    FROM actor_rentals
    ORDER BY rental_cnt DESC
    LIMIT 5
),
customers_who_rented_top_actors AS (
    /* 3. All distinct customers who rented a film with any of those actors */
    SELECT DISTINCT r.customer_id
    FROM top_actors  AS ta
    JOIN film_actor  AS fa ON fa.actor_id = ta.actor_id
    JOIN inventory   AS i  ON i.film_id   = fa.film_id
    JOIN rental      AS r  ON r.inventory_id = i.inventory_id
)
SELECT
    ROUND(
        100.0 * (SELECT COUNT(*) FROM customers_who_rented_top_actors)
        /      (SELECT COUNT(*) FROM customer)
    , 4) AS percentage_of_customers_with_top_5_actors;