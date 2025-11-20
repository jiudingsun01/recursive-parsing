WITH city_match AS (                                   -- 1. Cities starting with 'A' or containing a hyphen
    SELECT "city_id"
    FROM "city"
    WHERE "city" LIKE 'A%' 
       OR "city" LIKE '%-%'
),
customers_in_city AS (                                 -- 2. Customers living in those cities
    SELECT cu."customer_id"
    FROM "customer"  AS cu
    JOIN "address"  AS ad ON cu."address_id" = ad."address_id"
    WHERE ad."city_id" IN (SELECT "city_id" FROM city_match)
),
rental_durations AS (                                  -- 3. Rental hours for those customers
    SELECT r."inventory_id",
           (julianday(r."return_date") - julianday(r."rental_date")) * 24 AS hours
    FROM "rental" AS r
    WHERE r."customer_id" IN (SELECT "customer_id" FROM customers_in_city)
      AND r."return_date" IS NOT NULL
),
category_hours AS (                                    -- 4. Sum rental hours per film category
    SELECT fc."category_id",
           c."name" AS category_name,
           SUM(rd.hours) AS total_hours
    FROM rental_durations rd
    JOIN "inventory"      AS i  ON rd."inventory_id" = i."inventory_id"
    JOIN "film"           AS f  ON i."film_id"       = f."film_id"
    JOIN "film_category"  AS fc ON f."film_id"       = fc."film_id"
    JOIN "category"       AS c  ON fc."category_id"  = c."category_id"
    GROUP BY fc."category_id"
)
-- 5. Pick the category with the highest total rental hours
SELECT category_name,
       ROUND(total_hours, 4) AS total_rental_hours
FROM category_hours
ORDER BY total_hours DESC
LIMIT 1;