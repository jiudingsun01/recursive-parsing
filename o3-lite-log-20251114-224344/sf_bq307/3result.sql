WITH "first_gold" AS (
    SELECT
        "user_id",
        "name"  AS "badge_name",
        "date"
    FROM (
        SELECT
            "user_id",
            "name",
            "date",
            ROW_NUMBER() OVER (PARTITION BY "user_id" ORDER BY "date", "id") AS rn
        FROM STACKOVERFLOW.STACKOVERFLOW."BADGES"
        WHERE "class" = 1            -- only gold badges
    )
    WHERE rn = 1                     -- keep earliest gold badge per user
)
SELECT
    fg."badge_name"                                                     AS "badge_name",
    COUNT(*)                                                            AS "users_with_first_gold",
    AVG( (fg."date" - u."creation_date") / 86400000000.0 )              AS "avg_days_to_first_gold"
FROM "first_gold" fg
JOIN STACKOVERFLOW.STACKOVERFLOW."USERS" u
  ON u."id" = fg."user_id"
GROUP BY fg."badge_name"
ORDER BY "users_with_first_gold" DESC
LIMIT 10;