WITH first_gold AS (
    SELECT
        b."user_id",
        b."name"          AS "badge_name",
        b."date"          AS "badge_date",
        u."creation_date" AS "user_creation"
    FROM STACKOVERFLOW.STACKOVERFLOW."BADGES" b
    JOIN STACKOVERFLOW.STACKOVERFLOW."USERS"  u
      ON b."user_id" = u."id"
    WHERE b."class" = 1                                 -- gold badges only
    QUALIFY ROW_NUMBER() OVER (
                PARTITION BY b."user_id"
                ORDER BY b."date", b."id"
            ) = 1                                       -- keep first gold badge per user
)
SELECT
    "badge_name",
    COUNT(*) AS "users_with_badge_as_first_gold",
    ROUND(AVG( ("badge_date" - "user_creation") / 86400000000.0 ), 4) 
        AS "avg_days_from_signup_to_badge"
FROM first_gold
GROUP BY "badge_name"
ORDER BY "users_with_badge_as_first_gold" DESC, "badge_name"
LIMIT 10;