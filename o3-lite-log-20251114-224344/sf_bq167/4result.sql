WITH vote_counts AS (
    SELECT
        "FromUserId"        AS from_user_id,
        "ToUserId"          AS to_user_id,
        COUNT(DISTINCT "ForumMessageId") AS votes_given          -- distinct up-votes sent
    FROM META_KAGGLE.META_KAGGLE.FORUMMESSAGEVOTES
    GROUP BY
        "FromUserId",
        "ToUserId"
),
pair_directional AS (
    SELECT
        vc1.from_user_id            AS giver_user_id,
        vc1.to_user_id              AS receiver_user_id,
        vc1.votes_given             AS votes_from_giver_to_receiver,
        COALESCE(vc2.votes_given,0) AS votes_from_receiver_to_giver
    FROM vote_counts vc1
    LEFT JOIN vote_counts vc2
           ON vc2.from_user_id = vc1.to_user_id
          AND vc2.to_user_id   = vc1.from_user_id
)
SELECT
    u1."UserName"  AS "GiverUserName",
    u2."UserName"  AS "ReceiverUserName",
    pd.votes_from_giver_to_receiver  AS "UpvotesGiven",
    pd.votes_from_receiver_to_giver  AS "UpvotesReturned"
FROM pair_directional pd
JOIN META_KAGGLE.META_KAGGLE.USERS u1
     ON u1."Id" = pd.giver_user_id
JOIN META_KAGGLE.META_KAGGLE.USERS u2
     ON u2."Id" = pd.receiver_user_id
ORDER BY
    pd.votes_from_giver_to_receiver DESC,
    pd.votes_from_receiver_to_giver DESC
LIMIT 1;