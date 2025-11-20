WITH "FILTERED_USERS" AS (
    SELECT "age"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."USERS"
    WHERE "created_at" BETWEEN 1546300800000000   -- 01-Jan-2019 00:00:00
                          AND 1651363200000000    -- 30-Apr-2022 23:59:59
),
"AGE_STATS" AS (
    SELECT 
        MIN("age") AS "youngest_age",
        MAX("age") AS "oldest_age"
    FROM "FILTERED_USERS"
),
"AGE_COUNTS" AS (
    SELECT
        SUM(CASE WHEN "age" = (SELECT "youngest_age" FROM "AGE_STATS") THEN 1 ELSE 0 END) AS "youngest_count",
        SUM(CASE WHEN "age" = (SELECT "oldest_age" FROM "AGE_STATS") THEN 1 ELSE 0 END)  AS "oldest_count"
    FROM "FILTERED_USERS"
)
SELECT
    "oldest_age",
    "oldest_count",
    "youngest_age",
    "youngest_count",
    "oldest_count" - "youngest_count" AS "difference_in_number"
FROM "AGE_COUNTS"
CROSS JOIN "AGE_STATS";