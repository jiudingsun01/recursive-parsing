WITH
-- 1.  total badges each user has earned
USER_BADGE_COUNTS AS (
    SELECT
        "user_id",
        COUNT(*) AS "badge_count"
    FROM
        STACKOVERFLOW.STACKOVERFLOW.BADGES
    GROUP BY
        "user_id"
),
-- 2.  users who joined on or before 2021-10-01 together with their badge counts
ELIGIBLE_USERS AS (
    SELECT
        U."id"                                  AS "user_id",
        U."reputation",
        COALESCE(B."badge_count", 0)            AS "badge_count",
        DATEDIFF(
            'year',
            TO_DATE(TO_TIMESTAMP(U."creation_date" / 1000000)),
            '2021-10-01'
        )                                       AS "membership_years"
    FROM
        STACKOVERFLOW.STACKOVERFLOW.USERS U
        LEFT JOIN USER_BADGE_COUNTS B
            ON U."id" = B."user_id"
    WHERE
        TO_TIMESTAMP(U."creation_date" / 1000000) <= '2021-10-01'
)
-- 3.  average reputation and badges by complete membership years
SELECT
    "membership_years",
    ROUND(AVG("reputation"), 4)   AS "avg_reputation",
    ROUND(AVG("badge_count"), 4)  AS "avg_badges"
FROM
    ELIGIBLE_USERS
GROUP BY
    "membership_years"
ORDER BY
    "membership_years";