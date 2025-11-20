WITH pair_counts AS (   -- count distinct up-voted messages by giver → recipient
    SELECT
        "FromUserId"  AS giver_id,
        "ToUserId"    AS recipient_id,
        COUNT(DISTINCT "ForumMessageId") AS votes_from_to
    FROM META_KAGGLE.META_KAGGLE.FORUMMESSAGEVOTES
    GROUP BY "FromUserId", "ToUserId"
),
pair_with_return AS (   -- attach reverse direction (recipient → giver) counts
    SELECT
        pc1.giver_id,
        pc1.recipient_id,
        pc1.votes_from_to                              AS votes_received,
        COALESCE(pc2.votes_from_to, 0)                 AS votes_returned
    FROM pair_counts pc1
    LEFT JOIN pair_counts pc2
           ON pc2.giver_id     = pc1.recipient_id
          AND pc2.recipient_id = pc1.giver_id
),
ranked AS (             -- rank by highest received, then highest returned
    SELECT
        giver_id,
        recipient_id,
        votes_received,
        votes_returned,
        ROW_NUMBER() OVER (ORDER BY votes_received DESC, votes_returned DESC) AS rn
    FROM pair_with_return
)
SELECT
    COALESCE(giver."UserName", giver_id::STRING)      AS GiverUserName,
    COALESCE(rec."UserName", recipient_id::STRING)    AS RecipientUserName,
    votes_received  AS UpvotesReceived,
    votes_returned  AS UpvotesReturned
FROM ranked
LEFT JOIN META_KAGGLE.META_KAGGLE.USERS giver ON giver."Id" = ranked.giver_id
LEFT JOIN META_KAGGLE.META_KAGGLE.USERS rec   ON rec."Id"   = ranked.recipient_id
WHERE rn = 1;