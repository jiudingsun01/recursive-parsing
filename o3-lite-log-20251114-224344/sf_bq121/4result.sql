WITH user_info AS (
    SELECT
        "id"                                              AS user_id,
        DATEDIFF(
            'year',
            TO_TIMESTAMP_NTZ("creation_date" / 1000000),
            '2021-10-01'
        )                                                 AS membership_years,
        "reputation"                                      AS reputation
    FROM STACKOVERFLOW.STACKOVERFLOW.USERS
    WHERE TO_TIMESTAMP_NTZ("creation_date" / 1000000) <= '2021-10-01'
),
badge_counts AS (
    SELECT
        "user_id",
        COUNT(*)                                          AS badge_count
    FROM STACKOVERFLOW.STACKOVERFLOW.BADGES
    GROUP BY "user_id"
),
combined AS (
    SELECT
        ui.membership_years,
        ui.reputation,
        COALESCE(bc.badge_count, 0)                       AS badge_count
    FROM user_info ui
    LEFT JOIN badge_counts bc
           ON ui.user_id = bc."user_id"
)
SELECT
    membership_years,
    ROUND(AVG(reputation), 4)        AS avg_reputation,
    ROUND(AVG(badge_count), 4)       AS avg_badges
FROM combined
GROUP BY membership_years
ORDER BY membership_years;