WITH first_gold AS (
    SELECT
        b."name"                AS "badge_name",
        b."user_id",
        b."date"                AS "badge_date",
        u."creation_date"       AS "acct_creation"
    FROM STACKOVERFLOW.STACKOVERFLOW."BADGES" b
    JOIN STACKOVERFLOW.STACKOVERFLOW."USERS"  u
      ON b."user_id" = u."id"
    WHERE b."class" = 1                               -- gold badges only
    QUALIFY ROW_NUMBER() OVER (
                PARTITION BY b."user_id"
                ORDER BY b."date", b."id"
            ) = 1                                     -- each user's first gold badge
)
SELECT
    "badge_name",
    COUNT(*)                                                     AS "users_first_gold",
    ROUND(AVG( ("badge_date" - "acct_creation") / 86400000000.0 ), 4)
                                                                  AS "avg_days_from_creation"
FROM first_gold
GROUP BY "badge_name"
ORDER BY "users_first_gold" DESC
LIMIT 10;