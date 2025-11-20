WITH first_messages AS (
    /* 1.  Collect all first–message IDs from forum topics */
    SELECT 
        ft."FirstForumMessageId"            AS message_id
    FROM META_KAGGLE.META_KAGGLE."FORUMTOPICS" ft
    WHERE ft."FirstForumMessageId" IS NOT NULL
),
message_scores AS (
    /* 2.  For every first message, find its author and the count of
           distinct voters (the message score) */
    SELECT
        fm."Id"                             AS message_id,
        fm."PostUserId"                     AS user_id,
        COUNT(DISTINCT fmv."FromUserId")    AS message_score
    FROM first_messages  fm_ids
    JOIN META_KAGGLE.META_KAGGLE."FORUMMESSAGES"      fm
          ON fm."Id" = fm_ids.message_id
    LEFT JOIN META_KAGGLE.META_KAGGLE."FORUMMESSAGEVOTES" fmv
          ON fmv."ForumMessageId" = fm."Id"
    GROUP BY fm."Id", fm."PostUserId"
),
avg_score AS (
    /* 3.  Average score across all first messages */
    SELECT AVG(message_score) AS avg_message_score
    FROM message_scores
),
user_best_scores AS (
    /* 4.  For each user, keep the highest-scoring first message */
    SELECT
        user_id,
        MAX(message_score) AS best_message_score
    FROM message_scores
    GROUP BY user_id
),
ranked_users AS (
    /* 5.  Compute absolute difference from the global average */
    SELECT
        ubs.user_id,
        ubs.best_message_score,
        ABS(ubs.best_message_score - avg.avg_message_score) AS score_diff
    FROM user_best_scores ubs
    CROSS JOIN avg_score avg
)
SELECT
    usr."UserName",
    ROUND(rnk.score_diff, 4) AS "ScoreDifference"
FROM ranked_users rnk
JOIN META_KAGGLE.META_KAGGLE."USERS" usr
      ON usr."Id" = rnk.user_id
ORDER BY rnk.best_message_score DESC
LIMIT 3;