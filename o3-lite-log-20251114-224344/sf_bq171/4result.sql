WITH user_votes AS (
    -- total forum message up-votes each user received in 2019
    SELECT 
        "ToUserId"            AS "UserId",
        COUNT(*)              AS "UpvoteCount"
    FROM META_KAGGLE.META_KAGGLE.FORUMMESSAGEVOTES
    WHERE "ToUserId" IS NOT NULL
      AND EXTRACT(year FROM "VoteDate") = 2019
    GROUP BY "ToUserId"
),
avg_val AS (
    -- average number of 2019 up-votes per user
    SELECT AVG("UpvoteCount") AS "AvgUpvotes"
    FROM user_votes
),
diffs AS (
    -- difference between each user's count and the average
    SELECT 
        uv."UserId",
        uv."UpvoteCount",
        ABS(uv."UpvoteCount" - a."AvgUpvotes") AS "Diff"
    FROM user_votes uv
    CROSS JOIN avg_val a
),
ranked AS (
    -- attach usernames and rank by closeness to average, then alphabetically
    SELECT 
        u."UserName",
        d."Diff",
        ROW_NUMBER() OVER (ORDER BY d."Diff" ASC, u."UserName" ASC) AS rn
    FROM diffs d
    JOIN META_KAGGLE.META_KAGGLE.USERS u
      ON u."Id" = d."UserId"
)
SELECT 
    "UserName"
FROM ranked
WHERE rn = 1;