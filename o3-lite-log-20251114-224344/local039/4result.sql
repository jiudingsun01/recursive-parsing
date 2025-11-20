WITH rental_durations AS (
    SELECT
        cat.name AS category_name,
        (julianday(r."return_date") - julianday(r."rental_date")) * 24 AS rental_hours
    FROM "rental"       r
    JOIN "customer"     cu  ON cu."customer_id" = r."customer_id"
    JOIN "address"      ad  ON ad."address_id"  = cu."address_id"
    JOIN "city"         ci  ON ci."city_id"     = ad."city_id"
    JOIN "inventory"    iv  ON iv."inventory_id"= r."inventory_id"
    JOIN "film_category"fc  ON fc."film_id"     = iv."film_id"
    JOIN "category"     cat ON cat."category_id"= fc."category_id"
    WHERE r."return_date" IS NOT NULL
      AND (ci."city" LIKE 'A%' OR ci."city" LIKE '%-%')
)
SELECT
    category_name,
    ROUND(SUM(rental_hours), 4) AS total_rental_hours
FROM rental_durations
GROUP BY category_name
ORDER BY total_rental_hours DESC
LIMIT 1;