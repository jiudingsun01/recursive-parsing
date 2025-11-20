WITH first_payment_time AS (          -- 1. earliest payment moment per customer
    SELECT customer_id,
           MIN(payment_date) AS first_payment_date
    FROM payment
    GROUP BY customer_id
),
first_payment_rental AS (            -- 2. rentals that happened at that earliest moment
    SELECT p.customer_id,
           p.rental_id,
           f.rating
    FROM payment  p
    JOIN first_payment_time fp
         ON p.customer_id = fp.customer_id
        AND p.payment_date = fp.first_payment_date
    JOIN rental     r ON p.rental_id   = r.rental_id
    JOIN inventory  i ON r.inventory_id = i.inventory_id
    JOIN film       f ON i.film_id     = f.film_id
),
first_movie_per_customer AS (        -- 3. pick one rental (the one with the smallest rental_id)
    SELECT customer_id,
           rating
    FROM (
        SELECT customer_id,
               rating,
               MIN(rental_id) AS rental_id
        FROM first_payment_rental
        GROUP BY customer_id
    )
),
customer_totals AS (                 -- 4. totals for every customer
    SELECT customer_id,
           SUM(amount)                 AS total_amount,
           COUNT(DISTINCT rental_id)   AS total_rentals
    FROM payment
    GROUP BY customer_id
),
customer_with_first AS (             -- 5. combine the two previous CTEs
    SELECT ct.customer_id,
           fm.rating,
           ct.total_amount,
           (ct.total_rentals - 1) AS subsequent_rentals
    FROM customer_totals        ct
    JOIN first_movie_per_customer fm ON ct.customer_id = fm.customer_id
)
SELECT
    rating,
    ROUND(AVG(total_amount),      4) AS avg_total_amount_per_customer,
    ROUND(AVG(subsequent_rentals),4) AS avg_subsequent_rentals
FROM customer_with_first
GROUP BY rating
ORDER BY rating;