WITH user_years AS (
    SELECT
        u."id"                                              AS user_id,
        u."reputation",
        /* Convert micro-second epoch to timestamp, then compute full years (integer) between
           account creation and 2021-10-01 by dividing days by 365 */
        FLOOR(
            DATEDIFF(
                'day',
                TO_TIMESTAMP_LTZ(u."creation_date" / 1000000),
                '2021-10-01'
            ) / 365
        )                                                   AS years_active
    FROM STACKOVERFLOW.STACKOVERFLOW."USERS" u
    WHERE TO_TIMESTAMP_LTZ(u."creation_date" / 1000000) <= '2021-10-01'
),
badge_counts AS (
    SELECT
        b."user_id",
        COUNT(*)                                            AS badge_count
    FROM STACKOVERFLOW.STACKOVERFLOW."BADGES" b
    GROUP BY b."user_id"
),
combined AS (
    SELECT
        uy.years_active,
        uy."reputation",
        COALESCE(bc.badge_count, 0)                         AS badge_count
    FROM user_years uy
    LEFT JOIN badge_counts bc
           ON uy.user_id = bc."user_id"
)
SELECT
    years_active,
    ROUND(AVG("reputation"), 4)    AS avg_reputation,
    ROUND(AVG(badge_count), 4)     AS avg_badges
FROM combined
GROUP BY years_active
ORDER BY years_active;