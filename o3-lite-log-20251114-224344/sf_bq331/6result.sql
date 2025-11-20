WITH first_messages AS (
    SELECT DISTINCT 
           "FirstForumMessageId" AS message_id
    FROM META_KAGGLE.META_KAGGLE."FORUMTOPICS"
    WHERE "FirstForumMessageId" IS NOT NULL
),
message_scores AS (
    /*  Message score = number of distinct users who voted for that message */
    SELECT
        fm."Id"                       AS message_id,
        fm."PostUserId"               AS user_id,
        COUNT(DISTINCT fmv."FromUserId") AS message_score
    FROM META_KAGGLE.META_KAGGLE."FORUMMESSAGES" fm
    JOIN first_messages fm_ids
          ON fm."Id" = fm_ids.message_id
    LEFT JOIN META_KAGGLE.META_KAGGLE."FORUMMESSAGEVOTES" fmv
          ON fmv."ForumMessageId" = fm."Id"
    GROUP BY fm."Id", fm."PostUserId"
),
average_score AS (
    SELECT AVG(message_score) AS avg_score
    FROM message_scores
),
user_best_message AS (
    /* Keep each user's highest-scoring first message */
    SELECT
        user_id,
        message_score,
        ROW_NUMBER() OVER (PARTITION BY user_id 
                           ORDER BY message_score DESC, message_id) AS rn
    FROM message_scores
),
top_users AS (
    SELECT
        user_id,
        message_score
    FROM user_best_message
    WHERE rn = 1               -- only the best message per user
    ORDER BY message_score DESC
    LIMIT 3                    -- top three users
)
SELECT
    u."UserName"                                                      AS "Username",
    ROUND(ABS(tu.message_score - avg.avg_score), 4)                   AS "Score_Difference"
FROM top_users                tu
CROSS JOIN average_score      avg
JOIN META_KAGGLE.META_KAGGLE."USERS" u
  ON u."Id" = tu.user_id
ORDER BY tu.message_score DESC;