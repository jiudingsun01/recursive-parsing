WITH filtered_films AS (
    SELECT f.film_id
    FROM film              AS f
    JOIN film_category     AS fc ON fc.film_id = f.film_id
    JOIN category          AS c  ON c.category_id = fc.category_id
    WHERE c.name = 'Children'                       -- children's category
      AND f.language_id = (
            SELECT language_id                     -- English films
            FROM language
            WHERE name = 'English'
        )
      AND f.rating IN ('G', 'PG')                  -- rated G or PG
      AND f.length <= 120                          -- running time ≤ 120 minutes
      AND f.release_year BETWEEN '2000' AND '2010' -- release years 2000-2010
)
SELECT a.first_name || ' ' || a.last_name AS full_name
FROM actor        AS a
JOIN film_actor   AS fa ON fa.actor_id = a.actor_id
JOIN filtered_films ff  ON ff.film_id = fa.film_id
GROUP BY a.actor_id
ORDER BY COUNT(*) DESC
LIMIT 1;