WITH FIRST_GOLD AS (
    SELECT
        "user_id",
        "name",
        "date"
    FROM (
        SELECT
            "user_id",
            "name",
            "date",
            ROW_NUMBER() OVER (
                PARTITION BY "user_id"
                ORDER BY "date", "name"
            ) AS rn
        FROM STACKOVERFLOW.STACKOVERFLOW.BADGES
        WHERE "class" = 1       -- gold badges only
    )
    WHERE rn = 1                -- first gold badge for each user
),
FG_WITH_USER AS (
    SELECT
        fg."name",
        (fg."date" - u."creation_date") / 86400000000.0 AS days_to_badge
    FROM FIRST_GOLD fg
    JOIN STACKOVERFLOW.STACKOVERFLOW.USERS u
      ON fg."user_id" = u."id"
)
SELECT
    "name"                           AS "BADGE_NAME",
    COUNT(*)                         AS "USERS_COUNT",
    ROUND(AVG(days_to_badge), 4)     AS "AVG_DAYS_TO_BADGE"
FROM FG_WITH_USER
GROUP BY "name"
ORDER BY "USERS_COUNT" DESC
LIMIT 10;