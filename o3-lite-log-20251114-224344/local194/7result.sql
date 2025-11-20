WITH
-- 1.  Total money earned by every film
payment_per_film AS (
    SELECT  i.film_id,
            SUM(p.amount) AS total_revenue
    FROM    payment  p
    JOIN    rental   r ON r.rental_id   = p.rental_id
    JOIN    inventory i ON i.inventory_id = r.inventory_id
    GROUP BY i.film_id
),

-- 2.  How many actors appeared in every film
actor_count AS (
    SELECT  film_id,
            COUNT(actor_id) AS actor_cnt
    FROM    film_actor
    GROUP BY film_id
),

-- 3.  Revenue that belongs to ONE actor in every film
film_revenue AS (
    SELECT  pp.film_id,
            pp.total_revenue,
            ac.actor_cnt,
            pp.total_revenue * 1.0 / ac.actor_cnt AS per_actor_revenue
    FROM    payment_per_film pp
    JOIN    actor_count     ac ON ac.film_id = pp.film_id
),

-- 4.  Attach actor & film details
actor_film_revenue AS (
    SELECT  a.actor_id,
            a.first_name,
            a.last_name,
            f.film_id,
            f.title,
            fr.total_revenue,
            fr.per_actor_revenue
    FROM    actor       a
    JOIN    film_actor  fa ON fa.actor_id = a.actor_id
    JOIN    film_revenue fr ON fr.film_id = fa.film_id
    JOIN    film         f ON f.film_id   = fr.film_id
),

-- 5.  Rank films for every actor by total film-revenue
ranked AS (
    SELECT  afr.*,
            ROW_NUMBER() OVER (PARTITION BY actor_id
                               ORDER BY total_revenue DESC) AS rn
    FROM    actor_film_revenue afr
),

-- 6.  Keep only the TOP-3 films for every actor
top3 AS (
    SELECT *
    FROM   ranked
    WHERE  rn <= 3
),

-- 7.  Average of the (already divided) revenues in those TOP-3 films
avg_rev AS (
    SELECT  actor_id,
            AVG(per_actor_revenue) AS avg_top3_per_actor_revenue
    FROM    top3
    GROUP BY actor_id
)

-- 8.  Final output
SELECT  t.actor_id,
        t.first_name,
        t.last_name,
        t.film_id,
        t.title,
        ROUND(t.per_actor_revenue, 4) AS per_actor_revenue,
        ROUND(a.avg_top3_per_actor_revenue, 4) AS avg_per_actor_top3
FROM    top3 t
JOIN    avg_rev a ON a.actor_id = t.actor_id
ORDER BY t.actor_id, t.rn;