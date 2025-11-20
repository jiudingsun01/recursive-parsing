WITH first_messages AS (
    /* all first messages that open a forum topic */
    SELECT DISTINCT CAST("FirstForumMessageId" AS NUMBER) AS "MessageId"
    FROM META_KAGGLE.META_KAGGLE.FORUMTOPICS
    WHERE "FirstForumMessageId" IS NOT NULL
),
message_scores AS (
    /* score = number of distinct voters on the message */
    SELECT
        fm."MessageId",
        m."PostUserId"                     AS "UserId",
        COALESCE(COUNT(DISTINCT v."FromUserId"), 0) AS "MessageScore"
    FROM first_messages fm
    JOIN META_KAGGLE.META_KAGGLE.FORUMMESSAGES m
          ON m."Id" = fm."MessageId"
    LEFT JOIN META_KAGGLE.META_KAGGLE.FORUMMESSAGEVOTES v
          ON v."ForumMessageId" = m."Id"
    GROUP BY fm."MessageId", m."PostUserId"
),
avg_score AS (
    SELECT AVG("MessageScore") AS "AvgScore"
    FROM message_scores
),
user_best AS (
    /* each user’s best-scored first message */
    SELECT
        "UserId",
        MAX("MessageScore") AS "BestScore"
    FROM message_scores
    GROUP BY "UserId"
),
ranked_users AS (
    SELECT
        ub."UserId",
        ub."BestScore",
        a."AvgScore",
        ROW_NUMBER() OVER (ORDER BY ub."BestScore" DESC) AS "rk"
    FROM user_best ub
    CROSS JOIN avg_score a
)
SELECT
    u."UserName"                                           AS "username",
    TO_DECIMAL(ABS(ru."BestScore" - ru."AvgScore"), 18, 4) AS "score_difference"
FROM ranked_users ru
JOIN META_KAGGLE.META_KAGGLE.USERS u
     ON u."Id" = ru."UserId"
WHERE ru."rk" <= 3
ORDER BY ru."BestScore" DESC;