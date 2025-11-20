WITH film_revenue AS (               -- 1. total revenue per film
    SELECT
        f.film_id,
        SUM(p.amount) AS total_revenue
    FROM film            f
    JOIN inventory       i ON i.film_id     = f.film_id
    JOIN rental          r ON r.inventory_id = i.inventory_id
    JOIN payment         p ON p.rental_id   = r.rental_id
    GROUP BY f.film_id
),
actor_counts AS (                    -- 2. how many actors acted in each film
    SELECT
        film_id,
        COUNT(*) AS actor_count
    FROM film_actor
    GROUP BY film_id
),
actor_film_revenue AS (              -- 3. a film’s revenue share for each actor
    SELECT
        fa.actor_id,
        fa.film_id,
        f.title,
        COALESCE(fr.total_revenue, 0) / ac.actor_count AS actor_share
    FROM film_actor  fa
    JOIN actor_counts ac ON ac.film_id = fa.film_id
    LEFT JOIN film_revenue fr ON fr.film_id = fa.film_id
    JOIN film        f  ON f.film_id  = fa.film_id
),
ranked AS (                          -- 4. rank films by revenue share within each actor
    SELECT
        afr.*,
        ROW_NUMBER() OVER (
            PARTITION BY afr.actor_id
            ORDER BY afr.actor_share DESC
        ) AS rn
    FROM actor_film_revenue afr
)
-- 5. pick top-3 films per actor
SELECT
    a.actor_id,
    a.first_name,
    a.last_name,
    r.film_id,
    r.title,
    ROUND(r.actor_share, 4) AS average_revenue_per_actor
FROM ranked r
JOIN actor a ON a.actor_id = r.actor_id
WHERE r.rn <= 3
ORDER BY a.actor_id,
         r.actor_share DESC;