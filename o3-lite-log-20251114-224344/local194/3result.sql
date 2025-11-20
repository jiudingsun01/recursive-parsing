WITH film_revenue AS (       -- 1) total revenue earned by every film
    SELECT  i.film_id,
            SUM(p.amount) AS total_revenue
    FROM    payment  p
    JOIN    rental   r ON r."rental_id"  = p."rental_id"
    JOIN    inventory i ON i."inventory_id" = r."inventory_id"
    GROUP BY i.film_id
),
actor_per_film AS (          -- 2) how many actors played in every film
    SELECT  film_id,
            COUNT(*) AS actors_in_film
    FROM    film_actor
    GROUP BY film_id
),
actor_film_share AS (        -- 3) revenue share of each actor in each film
    SELECT  fa.actor_id,
            fa.film_id,
            fr.total_revenue,
            fr.total_revenue * 1.0 / apf.actors_in_film AS actor_revenue
    FROM    film_actor fa
    JOIN    film_revenue fr  ON fr.film_id = fa.film_id
    JOIN    actor_per_film apf ON apf.film_id = fa.film_id
),
ranked_films AS (            -- 4) rank films by total revenue for every actor
    SELECT  afs.*,
            ROW_NUMBER() OVER (PARTITION BY actor_id
                               ORDER BY total_revenue DESC) AS rn
    FROM    actor_film_share afs
),
top3 AS (                    -- 5) keep only the three highest–revenue films
    SELECT *
    FROM   ranked_films
    WHERE  rn <= 3
),
avg_share AS (               -- 6) average revenue per actor across those films
    SELECT  actor_id,
            AVG(actor_revenue) AS avg_actor_revenue
    FROM    top3
    GROUP BY actor_id
)
SELECT  a.actor_id,
        a.first_name,
        a.last_name,
        f.title                 AS film_title,
        ROUND(t.actor_revenue,4) AS actor_revenue,
        ROUND(ag.avg_actor_revenue,4) AS avg_revenue_top3
FROM    top3 t
JOIN    actor        a  ON a.actor_id = t.actor_id
JOIN    film         f  ON f.film_id  = t.film_id
JOIN    avg_share    ag ON ag.actor_id = t.actor_id
ORDER BY a.actor_id, t.total_revenue DESC;