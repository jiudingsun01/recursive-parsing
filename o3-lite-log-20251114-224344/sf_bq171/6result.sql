WITH votes_2019 AS (   -- total forum-message upvotes each user received in 2019
    SELECT 
        "ToUserId"   AS user_id,
        COUNT(*)     AS upvotes_2019
    FROM META_KAGGLE.META_KAGGLE.FORUMMESSAGEVOTES
    WHERE "ToUserId" IS NOT NULL
      AND "VoteDate" >= '2019-01-01'   -- start of 2019
      AND "VoteDate" <  '2020-01-01'   -- end of 2019 (exclusive)
    GROUP BY "ToUserId"
),
avg_val AS (          -- average number of 2019 upvotes per user
    SELECT AVG(upvotes_2019) AS avg_upvotes
    FROM votes_2019
),
diffs AS (            -- distance of each user’s upvotes from the average
    SELECT 
        v.user_id,
        v.upvotes_2019,
        ABS(v.upvotes_2019 - a.avg_upvotes) AS diff_from_avg
    FROM votes_2019 v
    CROSS JOIN avg_val a
),
min_diff AS (         -- smallest distance to the average
    SELECT MIN(diff_from_avg) AS min_diff
    FROM diffs
)
SELECT 
    u."UserName"
FROM META_KAGGLE.META_KAGGLE.USERS            u
JOIN diffs                                    d  ON u."Id" = d.user_id
JOIN min_diff                                 m  ON d.diff_from_avg = m.min_diff
ORDER BY u."UserName"        -- alphabetically first in case of tie
LIMIT 1;