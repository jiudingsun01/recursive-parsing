WITH rental_actor AS (
    /*Map every rental to the actor(s) featured in the rented film*/
    SELECT r.customer_id,
           fa.actor_id
    FROM rental AS r
    JOIN inventory  AS i  ON r.inventory_id = i.inventory_id
    JOIN film_actor AS fa ON i.film_id      = fa.film_id
),
top_actors AS (
    /*Top five actors by number of rentals*/
    SELECT actor_id
    FROM rental_actor
    GROUP BY actor_id
    ORDER BY COUNT(*) DESC
    LIMIT 5
),
customers_with_top_actors AS (
    /*Customers who rented at least one film featuring any of the top-five actors*/
    SELECT DISTINCT customer_id
    FROM rental_actor
    WHERE actor_id IN (SELECT actor_id FROM top_actors)
)
SELECT
    ROUND(
        (SELECT COUNT(*) FROM customers_with_top_actors) * 100.0
        /
        (SELECT COUNT(*) FROM customer)
    , 4) AS percentage_of_customers_who_rented_top_5_actors;