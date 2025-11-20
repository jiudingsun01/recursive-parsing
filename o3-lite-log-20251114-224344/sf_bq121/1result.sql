WITH users_pre_20211001 AS (
    SELECT
        "id",
        -- complete membership years as of 2021-10-01
        FLOOR(
            DATEDIFF(
                month,
                TO_DATE(TO_TIMESTAMP_LTZ("creation_date" / 1000000)),
                DATE '2021-10-01'
            ) / 12
        )                                                   AS membership_years,
        "reputation"
    FROM STACKOVERFLOW.STACKOVERFLOW."USERS"
    WHERE TO_TIMESTAMP_LTZ("creation_date" / 1000000) <= TIMESTAMP '2021-10-01 00:00:00'
),
badge_counts AS (
    SELECT
        "user_id",
        COUNT(*) AS badge_count
    FROM STACKOVERFLOW.STACKOVERFLOW."BADGES"
    WHERE TO_TIMESTAMP_LTZ("date" / 1000000) <= TIMESTAMP '2021-10-01 00:00:00'
    GROUP BY "user_id"
),
user_stats AS (
    SELECT
        u."id",
        u.membership_years,
        u."reputation",
        COALESCE(b.badge_count, 0) AS badge_count
    FROM users_pre_20211001 AS u
    LEFT JOIN badge_counts AS b
           ON u."id" = b."user_id"
)
SELECT
    membership_years,
    ROUND(AVG("reputation"), 4)  AS avg_reputation,
    ROUND(AVG(badge_count), 4)   AS avg_badges,
    COUNT(*)                     AS total_users
FROM user_stats
GROUP BY membership_years
ORDER BY membership_years;