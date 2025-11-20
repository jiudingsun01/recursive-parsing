WITH pair_counts AS (
    /* count distinct upvotes each user (giver) has cast for another user (receiver) */
    SELECT
        "FromUserId"  AS giver_id,
        "ToUserId"    AS receiver_id,
        COUNT(DISTINCT "ForumMessageId") AS votes_from_giver_to_receiver
    FROM META_KAGGLE.META_KAGGLE.FORUMMESSAGEVOTES
    GROUP BY giver_id, receiver_id
)

SELECT
    g."UserName"                                        AS giver_username,
    r."UserName"                                        AS receiver_username,
    pc.votes_from_giver_to_receiver                     AS votes_given,
    COALESCE(rc.votes_from_giver_to_receiver, 0)        AS votes_returned
FROM pair_counts pc
LEFT JOIN pair_counts rc
       ON rc.giver_id    = pc.receiver_id      -- reverse direction
      AND rc.receiver_id = pc.giver_id
JOIN META_KAGGLE.META_KAGGLE.USERS g  ON g."Id" = pc.giver_id
JOIN META_KAGGLE.META_KAGGLE.USERS r  ON r."Id" = pc.receiver_id
ORDER BY
    pc.votes_from_giver_to_receiver DESC,   -- greatest distinct upvotes received
    COALESCE(rc.votes_from_giver_to_receiver, 0) DESC
LIMIT 1;