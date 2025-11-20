WITH upvotes_2019 AS (
    SELECT 
        "ToUserId" AS user_id,
        COUNT(*) AS upvote_count
    FROM META_KAGGLE.META_KAGGLE.FORUMMESSAGEVOTES
    WHERE "VoteDate" >= '2019-01-01'
      AND "VoteDate" <  '2020-01-01'
    GROUP BY "ToUserId"
),
with_avg AS (
    SELECT
        user_id,
        upvote_count,
        AVG(upvote_count) OVER () AS avg_upvotes
    FROM upvotes_2019
),
closest AS (
    SELECT
        user_id,
        ABS(upvote_count - avg_upvotes) AS diff_to_avg
    FROM with_avg
)
SELECT 
    u."UserName"
FROM closest c
JOIN META_KAGGLE.META_KAGGLE.USERS u
  ON u."Id" = c.user_id
ORDER BY 
    c.diff_to_avg ASC,
    u."UserName" ASC
LIMIT 1;