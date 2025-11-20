WITH "FIRST_GOLD_BADGE_PER_USER" AS (
    SELECT
        b."name"        AS "BADGE_NAME",
        (b."date" - u."creation_date") / 86400000000.0 AS "DAYS_TO_BADGE",
        ROW_NUMBER() OVER (PARTITION BY b."user_id" ORDER BY b."date") AS "RN"
    FROM STACKOVERFLOW.STACKOVERFLOW.BADGES b
    JOIN STACKOVERFLOW.STACKOVERFLOW.USERS  u
          ON u."id" = b."user_id"
    WHERE b."class" = 1   -- gold badges
)
SELECT
    "BADGE_NAME",
    COUNT(*)                                            AS "USER_COUNT",
    ROUND(AVG("DAYS_TO_BADGE"), 4)                      AS "AVG_DAYS_TO_FIRST_GOLD"
FROM "FIRST_GOLD_BADGE_PER_USER"
WHERE "RN" = 1               -- only the first gold badge each user earned
GROUP BY "BADGE_NAME"
ORDER BY "USER_COUNT" DESC
LIMIT 10;