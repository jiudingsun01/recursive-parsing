WITH user_votes AS (
    /* upvotes each user received in 2019 */
    SELECT
        "ToUserId"           AS user_id,
        COUNT(*)             AS upvotes_2019
    FROM META_KAGGLE.META_KAGGLE.FORUMMESSAGEVOTES
    WHERE YEAR("VoteDate") = 2019
    GROUP BY "ToUserId"
),
avg_val AS (
    /* average number of upvotes per user */
    SELECT AVG(upvotes_2019) AS avg_upvotes
    FROM user_votes
),
closest AS (
    /* distance from each user's count to the average */
    SELECT
        uv.user_id,
        uv.upvotes_2019,
        ABS(uv.upvotes_2019 - av.avg_upvotes) AS diff
    FROM user_votes uv
    CROSS JOIN avg_val av
)
SELECT
    u."UserName"
FROM closest c
JOIN META_KAGGLE.META_KAGGLE.USERS u
  ON u."Id" = c.user_id
ORDER BY
    c.diff ASC,          -- closest to the average
    u."UserName" ASC     -- tie-breaker: alphabetical order
LIMIT 1;