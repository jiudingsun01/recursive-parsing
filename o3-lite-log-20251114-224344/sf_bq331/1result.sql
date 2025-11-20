WITH first_messages AS (  -- all first messages of every forum topic
    SELECT TO_NUMBER("FirstForumMessageId") AS "MessageId"
    FROM META_KAGGLE.META_KAGGLE.FORUMTOPICS
    WHERE "FirstForumMessageId" IS NOT NULL
),
votes_per_message AS (   -- distinct voters for every message
    SELECT 
        "ForumMessageId"       AS "MessageId",
        COUNT(DISTINCT "FromUserId") AS "VoteCnt"
    FROM META_KAGGLE.META_KAGGLE.FORUMMESSAGEVOTES
    GROUP BY "ForumMessageId"
),
message_scores AS (      -- score of each first message
    SELECT 
        fm."Id"                       AS "MessageId",
        fm."PostUserId"               AS "UserId",
        COALESCE(v."VoteCnt",0)       AS "MessageScore"
    FROM META_KAGGLE.META_KAGGLE.FORUMMESSAGES   fm
    JOIN first_messages f
          ON fm."Id" = f."MessageId"
    LEFT JOIN votes_per_message v
          ON fm."Id" = v."MessageId"
),
avg_score AS (           -- average score across all first messages
    SELECT AVG("MessageScore") AS "AvgScore"
    FROM message_scores
),
user_top_score AS (      -- each user's highest-scoring first message
    SELECT 
        "UserId",
        MAX("MessageScore") AS "TopScore"
    FROM message_scores
    GROUP BY "UserId"
),
ranked_users AS (        -- rank users by their top message score
    SELECT 
        u."UserName"                         AS "UserName",
        uts."TopScore",
        ABS(uts."TopScore" - a."AvgScore")   AS "ScoreDiff",
        ROW_NUMBER() OVER (ORDER BY uts."TopScore" DESC, uts."UserId") AS rn
    FROM user_top_score uts
    CROSS JOIN avg_score a
    JOIN META_KAGGLE.META_KAGGLE.USERS u
         ON u."Id" = uts."UserId"
)
SELECT 
    "UserName",
    ROUND("ScoreDiff",4) AS "difference_from_average"
FROM ranked_users
WHERE rn <= 3
ORDER BY rn;