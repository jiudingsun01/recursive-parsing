-- top three users with the most distinct forum-upvote senders
WITH received AS (
    SELECT
        "ToUserId"            AS user_id,
        COUNT(DISTINCT "FromUserId") AS distinct_upvotes_received
    FROM META_KAGGLE.META_KAGGLE.FORUMMESSAGEVOTES
    WHERE "ToUserId" IS NOT NULL
    GROUP BY "ToUserId"
), 
given AS (
    SELECT
        "FromUserId"          AS user_id,
        COUNT(DISTINCT "Id")  AS distinct_upvotes_given
    FROM META_KAGGLE.META_KAGGLE.FORUMMESSAGEVOTES
    WHERE "FromUserId" IS NOT NULL
    GROUP BY "FromUserId"
), 
top_received AS (
    SELECT *
    FROM received
    ORDER BY distinct_upvotes_received DESC
    LIMIT 3
)
SELECT
    u."UserName"                             AS "username",
    tr.distinct_upvotes_received             AS "distinct_upvotes_received",
    COALESCE(g.distinct_upvotes_given, 0)    AS "distinct_upvotes_given"
FROM top_received tr
LEFT JOIN given g
       ON tr.user_id = g.user_id
LEFT JOIN META_KAGGLE.META_KAGGLE.USERS u
       ON tr.user_id = u."Id"
ORDER BY tr.distinct_upvotes_received DESC;