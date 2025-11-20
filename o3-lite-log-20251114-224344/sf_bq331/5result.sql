WITH first_messages AS (
    /* All first messages for every forum topic */
    SELECT
        ft."FirstForumMessageId"        AS "MessageId",
        fm."PostUserId"                 AS "AuthorUserId"
    FROM META_KAGGLE.META_KAGGLE."FORUMTOPICS"  ft
    JOIN META_KAGGLE.META_KAGGLE."FORUMMESSAGES" fm
          ON fm."Id" = ft."FirstForumMessageId"
    WHERE ft."FirstForumMessageId" IS NOT NULL
),
message_scores AS (
    /* Message score = # distinct users who voted on the message */
    SELECT
        fm."MessageId",
        fm."AuthorUserId",
        COUNT(DISTINCT fmv."FromUserId") AS "MessageScore"
    FROM first_messages fm
    LEFT JOIN META_KAGGLE.META_KAGGLE."FORUMMESSAGEVOTES" fmv
           ON fmv."ForumMessageId" = fm."MessageId"
    GROUP BY fm."MessageId", fm."AuthorUserId"
),
average_score AS (
    /* Average score across all first messages */
    SELECT AVG("MessageScore") AS "AvgScore"
    FROM message_scores
),
ranked_messages AS (
    /* Rank messages by their score (desc) */
    SELECT
        ms.*,
        ROW_NUMBER() OVER (ORDER BY ms."MessageScore" DESC, ms."MessageId") AS rn
    FROM message_scores ms
)
SELECT
    u."UserName"                                                AS "username",
    ROUND(ABS(rm."MessageScore" - avg."AvgScore"), 4)           AS "score_difference"
FROM ranked_messages rm
CROSS JOIN average_score avg
JOIN META_KAGGLE.META_KAGGLE."USERS" u
     ON u."Id" = rm."AuthorUserId"
WHERE rm.rn <= 3
ORDER BY rm."MessageScore" DESC, rm."MessageId";