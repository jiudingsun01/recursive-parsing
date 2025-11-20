WITH votes_2019 AS (
    SELECT
        "ToUserId"   AS "UserId"
    FROM META_KAGGLE.META_KAGGLE.FORUMMESSAGEVOTES
    WHERE YEAR("VoteDate") = 2019
),
user_counts AS (
    SELECT
        "UserId",
        COUNT(*)     AS "UpvoteCnt"
    FROM votes_2019
    GROUP BY "UserId"
),
overall_avg AS (
    SELECT
        AVG("UpvoteCnt") AS "AvgUpvotes"
    FROM user_counts
),
user_diffs AS (
    SELECT
        uc."UserId",
        uc."UpvoteCnt",
        ABS(uc."UpvoteCnt" - oa."AvgUpvotes") AS "DiffFromAvg"
    FROM user_counts uc
    CROSS JOIN overall_avg oa
)
SELECT
    u."UserName"
FROM user_diffs ud
JOIN META_KAGGLE.META_KAGGLE.USERS u
  ON u."Id" = ud."UserId"
ORDER BY
    ud."DiffFromAvg" ASC,
    u."UserName"     ASC
LIMIT 1;