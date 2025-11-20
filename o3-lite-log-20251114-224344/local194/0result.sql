WITH film_revenue AS (
    /* 1.  Total revenue earned by each film                        */
    SELECT  i.film_id,
            SUM(p.amount) AS total_revenue
    FROM    payment  p
    JOIN    rental   r ON r.rental_id   = p.rental_id
    JOIN    inventory i ON i.inventory_id = r.inventory_id
    GROUP BY i.film_id
),
film_actor_cnt AS (
    /* 2.  How many actors acted in each film                       */
    SELECT  fa.film_id,
            COUNT(DISTINCT fa.actor_id) AS actor_cnt
    FROM    film_actor fa
    GROUP BY fa.film_id
),
film_actor_share AS (
    /* 3.  Revenue share for every actor-film combination           */
    SELECT  fa.actor_id,
            fa.film_id,
            COALESCE(fr.total_revenue,0) / fac.actor_cnt AS actor_share
    FROM    film_actor      fa
    JOIN    film_actor_cnt  fac ON fac.film_id = fa.film_id
    LEFT JOIN film_revenue  fr  ON fr.film_id  = fa.film_id
),
ranked AS (
    /* 4.  Rank films per actor by the actor’s revenue share        */
    SELECT  fas.*,
            ROW_NUMBER() OVER (PARTITION BY actor_id
                               ORDER BY actor_share DESC) AS rn
    FROM    film_actor_share fas
)

/* 5.  Top three revenue-generating films per actor with share     */
SELECT  a.actor_id,
        a.first_name || ' ' || a.last_name AS actor_name,
        f.title  AS film_title,
        ROUND(r.actor_share,4) AS revenue_per_actor
FROM    ranked r
JOIN    actor a ON a.actor_id = r.actor_id
JOIN    film  f ON f.film_id  = r.film_id
WHERE   r.rn <= 3
ORDER BY a.actor_id,
         r.actor_share DESC,
         f.title;