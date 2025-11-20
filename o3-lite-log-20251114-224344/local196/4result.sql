WITH
/* 1. identify the very first payment (and therefore the first rental) per customer */
first_payment AS (
    SELECT  customer_id,
            rental_id
    FROM   (
            SELECT  p.*,
                    ROW_NUMBER() OVER (PARTITION BY customer_id 
                                       ORDER BY payment_date, payment_id) AS rn
            FROM    payment p
           )
    WHERE   rn = 1
),

/* 2. fetch the rating of the film involved in that first rental */
first_payment_rating AS (
    SELECT  fp.customer_id,
            f.rating
    FROM    first_payment fp
    JOIN    rental   r ON r.rental_id   = fp.rental_id
    JOIN    inventory i ON i.inventory_id = r.inventory_id
    JOIN    film      f ON f.film_id      = i.film_id
),

/* 3. total amount each customer has ever spent */
customer_totals AS (
    SELECT  customer_id,
            SUM(amount) AS total_amount
    FROM    payment
    GROUP BY customer_id
),

/* 4. total number of rentals each customer has ever made */
customer_rentals AS (
    SELECT  customer_id,
            COUNT(*) AS total_rentals
    FROM    rental
    GROUP BY customer_id
)

/* 5. aggregate by rating of the first movie */
SELECT  fpr.rating,
        AVG(ct.total_amount)                    AS avg_total_amount_per_customer,
        AVG(cr.total_rentals - 1)               AS avg_subsequent_rentals
FROM    first_payment_rating fpr
JOIN    customer_totals   ct ON ct.customer_id = fpr.customer_id
JOIN    customer_rentals  cr ON cr.customer_id = fpr.customer_id
GROUP BY fpr.rating
ORDER BY fpr.rating;