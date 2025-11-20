WITH first_payment AS (
    /* Order every customer’s payments chronologically
       and keep only the very first one                       */
    SELECT  p.customer_id,
            p.rental_id,
            p.payment_date,
            ROW_NUMBER() OVER (PARTITION BY p.customer_id
                               ORDER BY p.payment_date,
                                        p.payment_id) AS rn
    FROM    payment AS p
),

customer_first_movie AS (
    /* Movie (rating) that belongs to the first payment        */
    SELECT  fp.customer_id,
            f.rating
    FROM    first_payment AS fp
    JOIN    rental      AS r   ON r.rental_id    = fp.rental_id
    JOIN    inventory   AS i   ON i.inventory_id = r.inventory_id
    JOIN    film        AS f   ON f.film_id      = i.film_id
    WHERE   fp.rn = 1
),

customer_total_spent AS (
    /* Total amount every customer has ever spent              */
    SELECT  customer_id,
            SUM(amount) AS total_spent
    FROM    payment
    GROUP BY customer_id
),

customer_rental_count AS (
    /* Total number of rentals each customer has made          */
    SELECT  customer_id,
            COUNT(*) AS total_rentals
    FROM    rental
    GROUP BY customer_id
),

combined AS (
    /* Join everything that is needed for the final measures   */
    SELECT  cfm.rating,
            cts.total_spent,
            (crc.total_rentals - 1) AS subsequent_rentals     -- rentals after the very first one
    FROM    customer_first_movie  AS cfm
    JOIN    customer_total_spent  AS cts ON cts.customer_id = cfm.customer_id
    JOIN    customer_rental_count AS crc ON crc.customer_id = cfm.customer_id
)

SELECT  rating,
        ROUND(AVG(total_spent),4)        AS avg_total_spent_per_customer,
        ROUND(AVG(subsequent_rentals),4) AS avg_subsequent_rentals
FROM    combined
GROUP BY rating
ORDER BY rating;