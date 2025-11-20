WITH "GOLD_BADGES" AS (   -- 1) only gold-class badges
    SELECT
        "user_id",
        "name",
        "date"
    FROM STACKOVERFLOW.STACKOVERFLOW."BADGES"
    WHERE "class" = 1
),
"FIRST_GOLD_PER_USER" AS (   -- 2) flag each user’s earliest gold badge(s) via window function
    SELECT
        gb."user_id",
        gb."name",
        gb."date",
        MIN(gb."date") OVER (PARTITION BY gb."user_id") AS "first_gold_date"
    FROM "GOLD_BADGES" gb
),
"FIRST_GOLD_BADGES" AS (     -- 3) keep only the badge(s) earned at that earliest gold date
    SELECT
        fg."user_id",
        fg."name",
        fg."date" AS "badge_date"
    FROM "FIRST_GOLD_PER_USER" fg
    WHERE fg."date" = fg."first_gold_date"
),
"AGG" AS (                   -- 4) aggregate counts and average days
    SELECT
        fgb."name"                                    AS "badge_name",
        COUNT(*)                                      AS "users_first_gold_count",
        AVG( (fgb."badge_date" - u."creation_date") / 86400000000.0 )
                                                     AS "avg_days_to_first_gold_badge"
    FROM "FIRST_GOLD_BADGES"              fgb
    JOIN STACKOVERFLOW.STACKOVERFLOW."USERS" u
          ON fgb."user_id" = u."id"
    GROUP BY fgb."name"
)
-- 5) return top 10 badges most commonly earned first
SELECT
    "badge_name",
    "users_first_gold_count",
    ROUND("avg_days_to_first_gold_badge", 4) AS "avg_days_to_first_gold_badge"
FROM "AGG"
ORDER BY "users_first_gold_count" DESC
LIMIT 10;