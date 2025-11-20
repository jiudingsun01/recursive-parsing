WITH first_messages AS (
    SELECT
        t."FirstForumMessageId" AS "MESSAGE_ID"
    FROM META_KAGGLE.META_KAGGLE."FORUMTOPICS" t
    WHERE t."FirstForumMessageId" IS NOT NULL
),
message_scores AS (
    SELECT
        fm."Id"          AS "MESSAGE_ID",
        fm."PostUserId"  AS "USER_ID",
        COALESCE(COUNT(DISTINCT fmv."FromUserId"), 0) AS "MESSAGE_SCORE"
    FROM first_messages f
    JOIN META_KAGGLE.META_KAGGLE."FORUMMESSAGES" fm
          ON fm."Id" = f."MESSAGE_ID"
    LEFT JOIN META_KAGGLE.META_KAGGLE."FORUMMESSAGEVOTES" fmv
          ON fmv."ForumMessageId" = fm."Id"
    GROUP BY fm."Id", fm."PostUserId"
),
avg_score AS (
    SELECT AVG("MESSAGE_SCORE") AS "AVG_SCORE"
    FROM message_scores
),
user_top_scores AS (
    SELECT
        "USER_ID",
        MAX("MESSAGE_SCORE") AS "TOP_MESSAGE_SCORE"
    FROM message_scores
    GROUP BY "USER_ID"
),
ranked_users AS (
    SELECT
        uts."USER_ID",
        uts."TOP_MESSAGE_SCORE",
        ROUND(ABS(uts."TOP_MESSAGE_SCORE" - a."AVG_SCORE"), 4) AS "SCORE_DIFFERENCE"
    FROM user_top_scores uts
    CROSS JOIN avg_score a
)
SELECT
    u."UserName"      AS "USERNAME",
    r."SCORE_DIFFERENCE"
FROM ranked_users r
JOIN META_KAGGLE.META_KAGGLE."USERS" u
     ON u."Id" = r."USER_ID"
ORDER BY r."TOP_MESSAGE_SCORE" DESC
LIMIT 3;