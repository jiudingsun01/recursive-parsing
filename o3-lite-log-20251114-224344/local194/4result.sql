WITH film_revenue AS (                 -- 1. total revenue for every film
    SELECT  i.film_id,
            SUM(p.amount) AS total_revenue
    FROM    payment  p
    JOIN    rental   r ON  p.rental_id   = r.rental_id
    JOIN    inventory i ON  r.inventory_id = i.inventory_id
    GROUP BY i.film_id
),
film_actor_cnt AS (                    -- 2. number of actors in every film
    SELECT  film_id,
            COUNT(*) AS actor_cnt
    FROM    film_actor
    GROUP BY film_id
),
film_rev_per_actor AS (                -- 3. revenue per actor for every film
    SELECT  fr.film_id,
            fr.total_revenue,
            fac.actor_cnt,
            fr.total_revenue * 1.0 / fac.actor_cnt AS revenue_per_actor
    FROM    film_revenue   fr
    JOIN    film_actor_cnt fac USING (film_id)
),
actor_film_rank AS (                   -- 4. bring actors in, rank films by revenue
    SELECT  fa.actor_id,
            a.first_name,
            a.last_name,
            frpa.film_id,
            f.title,
            frpa.total_revenue,
            frpa.revenue_per_actor,
            ROW_NUMBER() OVER (PARTITION BY fa.actor_id
                               ORDER BY frpa.total_revenue DESC) AS rn
    FROM    film_actor        fa
    JOIN    film_rev_per_actor frpa ON fa.film_id = frpa.film_id
    JOIN    actor             a   ON fa.actor_id = a.actor_id
    JOIN    film              f   ON fa.film_id  = f.film_id
)
-- 5. pick top-3 films for every actor
SELECT  actor_id,
        first_name,
        last_name,
        film_id,
        title,
        ROUND(total_revenue, 4)       AS total_film_revenue,
        ROUND(revenue_per_actor, 4)   AS avg_revenue_per_actor
FROM    actor_film_rank
WHERE   rn <= 3
ORDER BY actor_id, total_revenue DESC;