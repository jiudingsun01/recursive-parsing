WITH votes_received AS (
    SELECT 
        "ToUserId"          AS "UserId",
        COUNT(*)            AS "TotalDistinctUpvotesReceived"
    FROM META_KAGGLE.META_KAGGLE.FORUMMESSAGEVOTES
    WHERE "ToUserId" IS NOT NULL
    GROUP BY "ToUserId"
),
votes_given AS (
    SELECT 
        "FromUserId"        AS "UserId",
        COUNT(*)            AS "TotalDistinctUpvotesGiven"
    FROM META_KAGGLE.META_KAGGLE.FORUMMESSAGEVOTES
    WHERE "FromUserId" IS NOT NULL
    GROUP BY "FromUserId"
),
combined AS (
    SELECT
        r."UserId",
        r."TotalDistinctUpvotesReceived",
        COALESCE(g."TotalDistinctUpvotesGiven", 0) AS "TotalDistinctUpvotesGiven"
    FROM votes_received r
    LEFT JOIN votes_given g
           ON r."UserId" = g."UserId"
)
SELECT
    u."UserName"                                   AS "username",
    c."TotalDistinctUpvotesReceived"               AS "total_distinct_upvotes_received",
    c."TotalDistinctUpvotesGiven"                  AS "total_distinct_upvotes_given"
FROM combined c
JOIN META_KAGGLE.META_KAGGLE.USERS u
  ON c."UserId" = u."Id"
ORDER BY c."TotalDistinctUpvotesReceived" DESC
LIMIT 3;