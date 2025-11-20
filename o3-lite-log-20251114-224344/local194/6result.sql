WITH film_revenue AS (   -- 1. total revenue earned by every film
    SELECT  i.film_id,
            SUM(p.amount) AS total_revenue
    FROM    payment  p
    JOIN    rental   r ON r.rental_id   = p.rental_id
    JOIN    inventory i ON i.inventory_id = r.inventory_id
    GROUP BY i.film_id
),
actor_per_film AS (      -- 2. number of actors that played in every film
    SELECT  film_id,
            COUNT(*) AS actor_cnt
    FROM    film_actor
    GROUP BY film_id
),
film_actor_revenue AS (  -- 3. each actor’s share of every film’s revenue
    SELECT  fa.actor_id,
            fa.film_id,
            fr.total_revenue / apf.actor_cnt AS actor_revenue
    FROM    film_actor  fa
    JOIN    film_revenue fr  ON fr.film_id = fa.film_id
    JOIN    actor_per_film apf ON apf.film_id = fa.film_id
),
ranked AS (              -- 4. rank films per actor by revenue share
    SELECT  far.actor_id,
            a.first_name,
            a.last_name,
            f.title,
            far.actor_revenue,
            ROW_NUMBER() OVER (PARTITION BY far.actor_id 
                               ORDER BY far.actor_revenue DESC) AS rn
    FROM    film_actor_revenue far
    JOIN    actor a ON a.actor_id = far.actor_id
    JOIN    film  f ON f.film_id  = far.film_id
),
top3 AS (                -- 5. keep only the top-3 films per actor
    SELECT *
    FROM   ranked
    WHERE  rn <= 3
),
avg_top3 AS (            -- 6. average revenue share for those top-3 films
    SELECT  actor_id,
            AVG(actor_revenue) AS avg_revenue
    FROM    top3
    GROUP BY actor_id
)
SELECT  t.actor_id,
        t.first_name,
        t.last_name,
        t.title                AS film_title,
        ROUND(t.actor_revenue,4) AS actor_revenue,
        ROUND(a.avg_revenue,4) AS average_revenue_top3
FROM    top3 t
JOIN    avg_top3 a
  ON    a.actor_id = t.actor_id
ORDER BY t.actor_id,
         t.actor_revenue DESC;