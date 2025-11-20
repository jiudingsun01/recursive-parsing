WITH "USER_BADGE_COUNTS" AS (
    SELECT 
        "user_id",
        COUNT(*) AS "badge_count"
    FROM STACKOVERFLOW.STACKOVERFLOW.BADGES
    GROUP BY "user_id"
),
"MEMBERS" AS (
    SELECT
        u."id"                                                   AS "user_id",
        FLOOR(
            DATEDIFF(
                year,
                DATE_TRUNC('day', TO_TIMESTAMP(u."creation_date" / 1000000)),
                '2021-10-01'
            )
        )                                                        AS "membership_years",
        u."reputation",
        COALESCE(b."badge_count", 0)                             AS "badge_count"
    FROM STACKOVERFLOW.STACKOVERFLOW.USERS u
    LEFT JOIN "USER_BADGE_COUNTS" b
        ON u."id" = b."user_id"
    WHERE DATE_TRUNC('day', TO_TIMESTAMP(u."creation_date" / 1000000)) <= '2021-10-01'
)
SELECT
    "membership_years"                                   AS "complete_membership_years",
    ROUND(AVG("reputation"), 4)                          AS "average_reputation",
    ROUND(AVG("badge_count"), 4)                         AS "average_badges"
FROM "MEMBERS"
GROUP BY "membership_years"
ORDER BY "membership_years";