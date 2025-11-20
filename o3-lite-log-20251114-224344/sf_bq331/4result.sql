WITH first_messages AS (
    /* 1.  Identify the very first message of every forum topic            */
    SELECT
        fm."Id"           AS message_id,
        fm."PostUserId"   AS user_id
    FROM (
        SELECT
            "ForumTopicId",
            MIN("Id") AS first_message_id            -- earliest message in topic
        FROM META_KAGGLE.META_KAGGLE.FORUMMESSAGES
        GROUP BY "ForumTopicId"
    ) t
    JOIN META_KAGGLE.META_KAGGLE.FORUMMESSAGES fm
          ON fm."Id" = t.first_message_id
),
message_scores AS (
    /* 2.  Compute each first-message’s score = # distinct voters          */
    SELECT
        fm.message_id,
        fm.user_id,
        COALESCE(COUNT(DISTINCT fmv."FromUserId"),0) AS message_score
    FROM first_messages fm
    LEFT JOIN META_KAGGLE.META_KAGGLE.FORUMMESSAGEVOTES fmv
           ON fmv."ForumMessageId" = fm.message_id
    GROUP BY fm.message_id, fm.user_id
),
avg_score AS (
    /* 3.  Average score across all first messages                         */
    SELECT AVG(message_score) AS avg_message_score
    FROM message_scores
),
user_best AS (
    /* 4.  For each user, keep the highest-scoring first message           */
    SELECT
        user_id,
        MAX(message_score) AS best_message_score
    FROM message_scores
    GROUP BY user_id
),
ranked_users AS (
    /* 5.  Rank users by their best message score                          */
    SELECT
        ub.user_id,
        ub.best_message_score,
        ABS(ub.best_message_score - a.avg_message_score) AS abs_diff,
        ROW_NUMBER() OVER (ORDER BY ub.best_message_score DESC, ub.user_id) AS rn
    FROM user_best ub
    CROSS JOIN avg_score a
)
SELECT
    u."UserName"                                          AS "USERNAME",
    ROUND(r.abs_diff, 4)                                  AS "ABS_DIFF_FROM_AVG"
FROM ranked_users r
JOIN META_KAGGLE.META_KAGGLE.USERS u
  ON u."Id" = r.user_id
WHERE r.rn <= 3
ORDER BY r.rn;