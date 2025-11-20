WITH pair_counts AS (
    -- distinct up-votes from one user to another
    SELECT
        "FromUserId" AS from_user,
        "ToUserId"   AS to_user,
        COUNT(DISTINCT "ForumMessageId") AS votes_ab
    FROM META_KAGGLE.META_KAGGLE.FORUMMESSAGEVOTES
    GROUP BY from_user, to_user
),
mutual AS (
    -- add the opposite-direction vote count
    SELECT
        pc.from_user,
        pc.to_user,
        pc.votes_ab,                                         -- up-votes from from_user → to_user
        COALESCE(pc2.votes_ab, 0) AS votes_ba                -- up-votes from to_user → from_user
    FROM pair_counts pc
    LEFT JOIN pair_counts pc2
           ON pc2.from_user = pc.to_user
          AND pc2.to_user   = pc.from_user
)
SELECT
    u_from."UserName" AS "GiverUserName",
    u_to."UserName"   AS "ReceiverUserName",
    m.votes_ab        AS "Upvotes_Given",
    m.votes_ba        AS "Upvotes_Returned"
FROM mutual m
JOIN META_KAGGLE.META_KAGGLE.USERS u_from ON u_from."Id" = m.from_user
JOIN META_KAGGLE.META_KAGGLE.USERS u_to   ON u_to."Id"   = m.to_user
ORDER BY
    m.votes_ab DESC,
    m.votes_ba DESC
LIMIT 1;