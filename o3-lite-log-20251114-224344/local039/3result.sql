SELECT
    cat.name AS category_name,
    SUM((julianday(r.return_date) - julianday(r.rental_date)) * 24) AS total_rental_hours
FROM rental AS r
JOIN customer  AS cu  ON r.customer_id = cu.customer_id
JOIN address   AS ad  ON cu.address_id = ad.address_id
JOIN city      AS ci  ON ad.city_id    = ci.city_id
JOIN inventory AS inv ON r.inventory_id = inv.inventory_id
JOIN film      AS f   ON inv.film_id   = f.film_id
JOIN film_category AS fc ON f.film_id  = fc.film_id
JOIN category  AS cat ON fc.category_id = cat.category_id
WHERE (ci.city LIKE 'A%' OR ci.city LIKE '%-%')
  AND r.return_date IS NOT NULL
GROUP BY cat.category_id, cat.name
ORDER BY total_rental_hours DESC
LIMIT 1;