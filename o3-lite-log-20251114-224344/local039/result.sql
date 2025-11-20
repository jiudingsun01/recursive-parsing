WITH rental_data AS (
    SELECT
        fc.category_id,
        (julianday(r."return_date") - julianday(r."rental_date")) * 24.0 AS rental_hours
    FROM "rental"       r
    JOIN "customer"     cu ON cu."customer_id" = r."customer_id"
    JOIN "address"      ad ON ad."address_id"  = cu."address_id"
    JOIN "city"         ci ON ci."city_id"     = ad."city_id"
    JOIN "inventory"    i  ON i."inventory_id" = r."inventory_id"
    JOIN "film_category"fc ON fc."film_id"     = i."film_id"
    WHERE (ci."city" LIKE 'A%' OR ci."city" LIKE '%-%')
      AND r."return_date" IS NOT NULL
)
SELECT
    c."name"                    AS category,
    SUM(rd.rental_hours)        AS total_rental_hours
FROM rental_data rd
JOIN "category" c ON c."category_id" = rd."category_id"
GROUP BY c."name"
ORDER BY total_rental_hours DESC
LIMIT 1;