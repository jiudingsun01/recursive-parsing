WITH pair_counts AS (   -- distinct up-votes from one user to another
    SELECT
        "FromUserId"        AS user_a,
        "ToUserId"          AS user_b,
        COUNT(DISTINCT "Id") AS VOTES_AB
    FROM META_KAGGLE.META_KAGGLE.FORUMMESSAGEVOTES
    GROUP BY user_a, user_b
),
pair_combined AS (      -- add reverse-direction counts
    SELECT
        pc.user_a,
        pc.user_b,
        pc.VOTES_AB,
        COALESCE(rc.VOTES_AB, 0) AS VOTES_BA
    FROM pair_counts pc
    LEFT JOIN pair_counts rc
           ON rc.user_a = pc.user_b
          AND rc.user_b = pc.user_a
)
SELECT
    ua."UserName" AS "GiverUserName",
    ub."UserName" AS "RecipientUserName",
    pc.VOTES_AB   AS "Upvotes_Given",
    pc.VOTES_BA   AS "Upvotes_Returned"
FROM pair_combined pc
JOIN META_KAGGLE.META_KAGGLE.USERS ua ON ua."Id" = pc.user_a
JOIN META_KAGGLE.META_KAGGLE.USERS ub ON ub."Id" = pc.user_b
ORDER BY pc.VOTES_AB DESC, pc.VOTES_BA DESC
LIMIT 1;