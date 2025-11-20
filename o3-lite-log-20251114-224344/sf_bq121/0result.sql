WITH user_base AS (
    /* Users who joined on or before 2021-10-01 */
    SELECT
        "id"                                        AS user_id,
        "reputation"                                AS reputation,
        TO_TIMESTAMP_NTZ("creation_date" / 1000000)::DATE AS join_date
    FROM STACKOVERFLOW.STACKOVERFLOW.USERS
    WHERE TO_TIMESTAMP_NTZ("creation_date" / 1000000)::DATE <= '2021-10-01'
),
badge_counts AS (
    /* Total badges earned by each user */
    SELECT
        "user_id"      AS user_id,
        COUNT(*)       AS badge_count
    FROM STACKOVERFLOW.STACKOVERFLOW.BADGES
    GROUP BY "user_id"
),
user_stats AS (
    /* Combine users with their badge totals */
    SELECT
        ub.user_id,
        ub.reputation,
        COALESCE(bc.badge_count, 0)                                 AS badge_count,
        DATEDIFF('year', ub.join_date, '2021-10-01')                AS membership_years
    FROM user_base AS ub
    LEFT JOIN badge_counts AS bc
        ON ub.user_id = bc.user_id
)
SELECT
    membership_years,
    ROUND(AVG(reputation), 4)   AS avg_reputation,
    ROUND(AVG(badge_count), 4)  AS avg_badges
FROM user_stats
GROUP BY membership_years
ORDER BY membership_years;