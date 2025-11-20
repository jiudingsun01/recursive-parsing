WITH gold_badges AS (
    -- all gold-class badges only
    SELECT
        "user_id",
        "name",
        "date"
    FROM STACKOVERFLOW.STACKOVERFLOW.BADGES
    WHERE "class" = 1                     -- gold badges
),
first_gold_per_user AS (
    -- earliest gold badge date for every user
    SELECT
        "user_id",
        MIN("date") AS first_gold_date
    FROM gold_badges
    GROUP BY "user_id"
),
first_gold_badges AS (
    -- the badge(s) earned on that first-gold date
    SELECT
        gb."name",
        gb."user_id",
        gb."date"
    FROM gold_badges        gb
    JOIN first_gold_per_user fg
          ON  gb."user_id" = fg."user_id"
          AND gb."date"    = fg.first_gold_date
),
fg_with_user AS (
    -- attach account-creation date and compute days to first gold
    SELECT
        fgb."name",
        fgb."user_id",
        ( fgb."date" - u."creation_date" ) / 86400000000.0 AS days_to_first
    FROM first_gold_badges              fgb
    JOIN STACKOVERFLOW.STACKOVERFLOW.USERS   u
          ON fgb."user_id" = u."id"
)
SELECT
    "name"                                          AS "badge_name",
    COUNT(*)                                        AS "users_with_as_first_gold",
    ROUND(AVG(days_to_first), 4)                    AS "avg_days_to_first_gold"
FROM fg_with_user
GROUP BY "name"
ORDER BY "users_with_as_first_gold" DESC, "badge_name"
LIMIT 10;