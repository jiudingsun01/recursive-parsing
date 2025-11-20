WITH first_gold AS (
    SELECT
        "user_id",
        "name",
        "date"
    FROM (
        SELECT
            "user_id",
            "name",
            "date",
            ROW_NUMBER() OVER (PARTITION BY "user_id" ORDER BY "date", "id") AS rn
        FROM STACKOVERFLOW.STACKOVERFLOW.BADGES
        WHERE "class" = 1               -- gold badges only
    )
    WHERE rn = 1                         -- keep only the first gold badge per user
)
SELECT
    fg."name"                                            AS "BADGE_NAME",
    COUNT(*)                                             AS "USERS_FIRST_GOLD",
    AVG( (fg."date" - u."creation_date") / 86400000000.0 ) AS "AVG_DAYS_FROM_CREATION"
FROM first_gold fg
JOIN STACKOVERFLOW.STACKOVERFLOW.USERS u
  ON fg."user_id" = u."id"
GROUP BY fg."name"
ORDER BY "USERS_FIRST_GOLD" DESC
LIMIT 10;