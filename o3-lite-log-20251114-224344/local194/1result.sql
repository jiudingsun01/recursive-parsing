WITH film_revenue AS (                 -- 1. total revenue per film
    SELECT  i.film_id,
            SUM(p.amount) AS total_revenue
    FROM    payment  p
    JOIN    rental   r ON r.rental_id   = p.rental_id
    JOIN    inventory i ON i.inventory_id = r.inventory_id
    GROUP BY i.film_id
),
film_actor_counts AS (                 -- 2. how many actors played in every film
    SELECT  film_id,
            COUNT(*) AS actor_cnt
    FROM    film_actor
    GROUP BY film_id
),
film_actor_revenue AS (                -- 3. each actor’s share of a film’s revenue
    SELECT  fa.actor_id,
            fa.film_id,
            fr.total_revenue * 1.0 / fac.actor_cnt  AS actor_rev      -- equal split
    FROM    film_actor       fa
    JOIN    film_revenue     fr  ON fr.film_id  = fa.film_id
    JOIN    film_actor_counts fac ON fac.film_id = fa.film_id
),
ranked AS (                            -- 4. rank films by revenue share per actor
    SELECT  far.*,
            ROW_NUMBER() OVER (PARTITION BY actor_id 
                                ORDER BY actor_rev DESC) AS rn
    FROM    film_actor_revenue far
),
top3 AS (                              -- 5. keep only top-3 films per actor
    SELECT  *
    FROM    ranked
    WHERE   rn <= 3
),
avg_top3 AS (                          -- 6. average revenue (on the top-3) per actor
    SELECT  actor_id,
            AVG(actor_rev) AS avg_rev
    FROM    top3
    GROUP BY actor_id
)
-- 7. final result
SELECT  a.actor_id,
        a.first_name,
        a.last_name,
        f.title              AS film_title,
        ROUND(t.actor_rev,4) AS actor_revenue,
        ROUND(at.avg_rev,4)  AS avg_top3_actor_revenue
FROM    top3          t
JOIN    actor         a  ON a.actor_id = t.actor_id
JOIN    film          f  ON f.film_id  = t.film_id
JOIN    avg_top3      at ON at.actor_id = t.actor_id
ORDER BY a.actor_id, t.actor_rev DESC;