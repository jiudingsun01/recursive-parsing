WITH user_votes AS (
    SELECT 
        "ToUserId"          AS "UserId",
        COUNT(*)            AS "Upvotes"
    FROM META_KAGGLE.META_KAGGLE."FORUMMESSAGEVOTES"
    WHERE "VoteDate" >= '2019-01-01'
      AND "VoteDate" <  '2020-01-01'
      AND "ToUserId" IS NOT NULL
    GROUP BY "ToUserId"
),
avg_upvotes AS (
    SELECT AVG("Upvotes") AS "AvgUpvotes"
    FROM user_votes
),
diffs AS (
    SELECT 
        uv."UserId",
        uv."Upvotes",
        au."AvgUpvotes",
        ABS(uv."Upvotes" - au."AvgUpvotes") AS "DiffFromAvg"
    FROM user_votes uv
    CROSS JOIN avg_upvotes au
)
SELECT u."UserName"
FROM diffs d
JOIN META_KAGGLE.META_KAGGLE."USERS" u
  ON u."Id" = d."UserId"
ORDER BY d."DiffFromAvg" ASC,
         u."UserName"     ASC
LIMIT 1;