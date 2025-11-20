WITH first_messages AS (   -- all first messages of every forum topic
    SELECT 
        CAST(ft."FirstForumMessageId" AS NUMBER)      AS "MessageId"
    FROM META_KAGGLE.META_KAGGLE."FORUMTOPICS" ft
    WHERE ft."FirstForumMessageId" IS NOT NULL
), first_message_authors AS (  -- author of each first message
    SELECT 
        fm."Id"                 AS "MessageId",
        fm."PostUserId"         AS "UserId"
    FROM META_KAGGLE.META_KAGGLE."FORUMMESSAGES" fm
    JOIN first_messages f
        ON fm."Id" = f."MessageId"
), first_message_scores AS (   -- score = # distinct voters on that message
    SELECT
        fma."MessageId",
        fma."UserId",
        COALESCE(COUNT(DISTINCT fmv."FromUserId"), 0) AS "MessageScore"
    FROM first_message_authors fma
    LEFT JOIN META_KAGGLE.META_KAGGLE."FORUMMESSAGEVOTES" fmv
        ON fma."MessageId" = fmv."ForumMessageId"
    GROUP BY fma."MessageId", fma."UserId"
), avg_score AS (              -- average score across all first messages
    SELECT AVG("MessageScore") AS "AvgScore"
    FROM first_message_scores
), user_best_score AS (        -- best (highest) first-message score per user
    SELECT
        "UserId",
        MAX("MessageScore") AS "BestScore"
    FROM first_message_scores
    GROUP BY "UserId"
), ranked_users AS (           -- rank users by their best score
    SELECT
        u."UserName",
        ub."BestScore",
        ABS(ub."BestScore" - a."AvgScore") AS "ScoreDifference",
        ROW_NUMBER() OVER (ORDER BY ub."BestScore" DESC) AS rn
    FROM user_best_score ub
    CROSS JOIN avg_score a
    JOIN META_KAGGLE.META_KAGGLE."USERS" u
      ON u."Id" = ub."UserId"
)
SELECT 
    "UserName",
    ROUND("ScoreDifference", 4) AS "ScoreDifference"
FROM ranked_users
WHERE rn <= 3
ORDER BY rn;