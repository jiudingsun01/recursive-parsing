WITH rentals_per_actor AS (
    /* how many rentals each actor appears in */
    SELECT fa.actor_id,
           COUNT(r.rental_id) AS rental_count
    FROM film_actor      fa
    JOIN inventory       i  ON i.film_id      = fa.film_id
    JOIN rental          r  ON r.inventory_id = i.inventory_id
    GROUP BY fa.actor_id
),
top_actors AS (
    /* choose the five actors with the most rentals */
    SELECT actor_id
    FROM rentals_per_actor
    ORDER BY rental_count DESC
    LIMIT 5
),
customers_with_top_actors AS (
    /* customers who rented at least one film featuring any of the top-5 actors */
    SELECT DISTINCT r.customer_id
    FROM rental    r
    JOIN inventory i  ON i.inventory_id = r.inventory_id
    JOIN film_actor fa ON fa.film_id    = i.film_id
    WHERE fa.actor_id IN (SELECT actor_id FROM top_actors)
),
totals AS (
    SELECT
        (SELECT COUNT(*)         FROM customers_with_top_actors) AS top_customer_cnt,
        (SELECT COUNT(DISTINCT customer_id) FROM customer)       AS total_customer_cnt
)
SELECT ROUND(1.0 * top_customer_cnt / total_customer_cnt * 100, 4) AS percentage_of_customers
FROM totals;