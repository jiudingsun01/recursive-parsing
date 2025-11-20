WITH english_children_films AS (
    SELECT f.film_id
    FROM film               AS f
    JOIN language           AS l  ON f.language_id = l.language_id
    JOIN film_category      AS fc ON f.film_id     = fc.film_id
    JOIN category           AS c  ON fc.category_id = c.category_id
    WHERE l.name  = 'English'
      AND c.name  = 'Children'
      AND f.rating IN ('G', 'PG')
      AND f.length <= 120
      AND CAST(f.release_year AS INTEGER) BETWEEN 2000 AND 2010
)
SELECT  a.first_name || ' ' || a.last_name  AS actor_full_name
FROM    actor        AS a
JOIN    film_actor   AS fa ON a.actor_id = fa.actor_id
JOIN    english_children_films ecf ON fa.film_id = ecf.film_id
GROUP BY a.actor_id
ORDER BY COUNT(*) DESC, actor_full_name
LIMIT 1;