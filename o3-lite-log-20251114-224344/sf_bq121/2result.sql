WITH "USER_BADGE_COUNTS" AS (
    SELECT 
        "user_id", 
        COUNT(*) AS "badge_count"
    FROM STACKOVERFLOW.STACKOVERFLOW."BADGES"
    GROUP BY "user_id"
), 
"USERS_ENRICHED" AS (
    SELECT
        u."id"                                   AS "user_id",
        u."reputation",
        COALESCE(b."badge_count", 0)             AS "badge_count",
        TO_DATE( TO_TIMESTAMP( u."creation_date" / 1000000 ) ) AS "join_date"
    FROM STACKOVERFLOW.STACKOVERFLOW."USERS" u
    LEFT JOIN "USER_BADGE_COUNTS" b
           ON u."id" = b."user_id"
), 
"USERS_FILTERED" AS (
    /* keep only users who joined on or before 2021-10-01 and compute complete years of membership */
    SELECT
        "user_id",
        "reputation",
        "badge_count",
        DATEDIFF('year', "join_date", DATE '2021-10-01') AS "years_member"
    FROM "USERS_ENRICHED"
    WHERE "join_date" <= DATE '2021-10-01'
)
SELECT
    "years_member",
    COUNT(*)                             AS "user_count",
    ROUND(AVG("reputation"), 4)          AS "avg_reputation",
    SUM("badge_count")                   AS "total_badges",
    ROUND(AVG("badge_count"), 4)         AS "avg_badges_per_user"
FROM "USERS_FILTERED"
GROUP BY "years_member"
ORDER BY "years_member";