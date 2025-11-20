WITH badge_counts AS (           -- total badges per user
    SELECT
        "user_id",
        COUNT(*) AS "BADGE_COUNT"
    FROM STACKOVERFLOW.STACKOVERFLOW.BADGES
    GROUP BY "user_id"
),
users_with_tenure AS (           -- users who joined on or before 2021-10-01
    SELECT
        u."id"                                                                   AS "USER_ID",
        u."reputation"                                                           AS "REPUTATION",
        COALESCE(b."BADGE_COUNT", 0)                                             AS "BADGE_COUNT",
        FLOOR(
            DATEDIFF(
                year,
                TO_TIMESTAMP_NTZ(u."creation_date" / 1000000),                   -- join date
                TO_TIMESTAMP_NTZ('2021-10-01')                                   -- cut-off date
            )
        )                                                                        AS "COMPLETE_YEARS"
    FROM STACKOVERFLOW.STACKOVERFLOW.USERS AS u
    LEFT JOIN badge_counts AS b
        ON u."id" = b."user_id"
    WHERE u."creation_date" IS NOT NULL
      AND TO_TIMESTAMP_NTZ(u."creation_date" / 1000000)
          <= TO_TIMESTAMP_NTZ('2021-10-01')
)
SELECT
    "COMPLETE_YEARS"                              AS "COMPLETE_YEARS_MEMBER",
    ROUND(AVG("REPUTATION"), 4)                   AS "AVG_REPUTATION",
    ROUND(AVG("BADGE_COUNT"), 4)                  AS "AVG_BADGES"
FROM users_with_tenure
GROUP BY "COMPLETE_YEARS"
ORDER BY "COMPLETE_YEARS";