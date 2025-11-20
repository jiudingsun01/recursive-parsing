WITH votes_2019 AS (
    SELECT
        "ToUserId"   AS user_id
    FROM META_KAGGLE.META_KAGGLE.FORUMMESSAGEVOTES
    WHERE EXTRACT(year FROM "VoteDate") = 2019
),
user_counts AS (
    SELECT
        user_id,
        COUNT(*)       AS upvotes_2019
    FROM votes_2019
    GROUP BY user_id
),
avg_table AS (
    SELECT
        AVG(upvotes_2019) AS avg_upvotes
    FROM user_counts
),
diffs AS (
    SELECT
        uc.user_id,
        ABS(uc.upvotes_2019 - a.avg_upvotes) AS diff_to_avg
    FROM user_counts uc
    CROSS JOIN avg_table a
)
SELECT
    u."UserName"
FROM diffs d
JOIN META_KAGGLE.META_KAGGLE.USERS u
  ON u."Id" = d.user_id
ORDER BY
    d.diff_to_avg ASC,
    u."UserName"   ASC
LIMIT 1;