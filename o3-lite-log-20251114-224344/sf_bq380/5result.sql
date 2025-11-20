WITH received_counts AS (
    SELECT 
        "ToUserId"      AS "UserId",
        COUNT(DISTINCT "Id") AS "UpvotesReceived"
    FROM META_KAGGLE.META_KAGGLE.FORUMMESSAGEVOTES
    WHERE "ToUserId" IS NOT NULL
    GROUP BY "ToUserId"
),
given_counts AS (
    SELECT
        "FromUserId"    AS "UserId",
        COUNT(DISTINCT "Id") AS "UpvotesGiven"
    FROM META_KAGGLE.META_KAGGLE.FORUMMESSAGEVOTES
    WHERE "FromUserId" IS NOT NULL
    GROUP BY "FromUserId"
),
combined AS (
    SELECT
        rc."UserId",
        rc."UpvotesReceived",
        COALESCE(gc."UpvotesGiven", 0) AS "UpvotesGiven"
    FROM received_counts rc
    LEFT JOIN given_counts gc
        ON rc."UserId" = gc."UserId"
)
SELECT
    u."UserName",
    c."UpvotesReceived",
    c."UpvotesGiven"
FROM combined c
JOIN META_KAGGLE.META_KAGGLE.USERS u
    ON u."Id" = c."UserId"
ORDER BY c."UpvotesReceived" DESC
LIMIT 3;