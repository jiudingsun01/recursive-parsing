WITH "USER_VOTES" AS (
    SELECT 
        "ToUserId"          AS "USER_ID",
        COUNT(*)            AS "UPVOTES"
    FROM META_KAGGLE.META_KAGGLE.FORUMMESSAGEVOTES
    WHERE "ToUserId" IS NOT NULL
      AND YEAR("VoteDate") = 2019
    GROUP BY "ToUserId"
),
"AVG_VOTES" AS (
    SELECT 
        AVG("UPVOTES") AS "AVG_UPVOTES"
    FROM "USER_VOTES"
),
"DIFFS" AS (
    SELECT 
        uv."USER_ID",
        uv."UPVOTES",
        ABS(uv."UPVOTES" - av."AVG_UPVOTES") AS "DIFF"
    FROM "USER_VOTES" uv
    CROSS JOIN "AVG_VOTES" av
)
SELECT 
    u."UserName",
    u."DisplayName",
    d."UPVOTES",
    ROUND(av."AVG_UPVOTES", 4) AS "AVERAGE_UPVOTES"
FROM "DIFFS" d
JOIN META_KAGGLE.META_KAGGLE.USERS u
  ON u."Id" = d."USER_ID"
CROSS JOIN "AVG_VOTES" av
QUALIFY ROW_NUMBER() OVER (ORDER BY d."DIFF" ASC, u."UserName" ASC) = 1;