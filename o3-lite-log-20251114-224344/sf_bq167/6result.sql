WITH pair_votes AS (
    -- count how many times each user up-voted another user
    SELECT
        "FromUserId"  AS giver_id,
        "ToUserId"    AS recipient_id,
        COUNT(*)      AS votes_given
    FROM META_KAGGLE.META_KAGGLE.FORUMMESSAGEVOTES
    GROUP BY giver_id, recipient_id
),
pair_with_return AS (
    -- attach the number of up-votes that went in the reverse direction
    SELECT
        pv.giver_id,
        pv.recipient_id,
        pv.votes_given,
        COALESCE(pv_back.votes_given, 0) AS votes_returned
    FROM pair_votes pv
    LEFT JOIN pair_votes pv_back
           ON pv_back.giver_id     = pv.recipient_id
          AND pv_back.recipient_id = pv.giver_id
)
SELECT
    giver."UserName"     AS "GiverUserName",
    recipient."UserName" AS "RecipientUserName",
    pair_with_return.votes_given    AS "UpvotesGivenFromGiverToRecipient",
    pair_with_return.votes_returned AS "UpvotesGivenBackFromRecipientToGiver"
FROM pair_with_return
LEFT JOIN META_KAGGLE.META_KAGGLE.USERS giver
       ON giver."Id" = pair_with_return.giver_id
LEFT JOIN META_KAGGLE.META_KAGGLE.USERS recipient
       ON recipient."Id" = pair_with_return.recipient_id
ORDER BY
    pair_with_return.votes_given    DESC,
    pair_with_return.votes_returned DESC
LIMIT 1;