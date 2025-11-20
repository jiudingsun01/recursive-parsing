WITH directed AS (               -- total distinct up-votes each user gave another user
    SELECT
        "FromUserId" AS giver_id,
        "ToUserId"   AS receiver_id,
        COUNT(*)     AS votes_given
    FROM META_KAGGLE.META_KAGGLE.FORUMMESSAGEVOTES
    WHERE "FromUserId" IS NOT NULL
      AND "ToUserId"   IS NOT NULL
      AND "FromUserId" <> "ToUserId"      -- ignore self-votes
    GROUP BY "FromUserId", "ToUserId"
),
paired AS (                     -- attach the votes that came back in the opposite direction
    SELECT
        d.giver_id,
        d.receiver_id,
        d.votes_given,
        COALESCE(r.votes_given, 0) AS votes_returned
    FROM directed d
    LEFT JOIN directed r
           ON  r.giver_id    = d.receiver_id
           AND r.receiver_id = d.giver_id
)

SELECT
    gu."UserName"                     AS "GIVER_USERNAME",
    ru."UserName"                     AS "RECEIVER_USERNAME",
    paired.votes_given                AS "UPVOTES_GIVEN",
    paired.votes_returned             AS "UPVOTES_RETURNED"
FROM paired
LEFT JOIN META_KAGGLE.META_KAGGLE.USERS gu
       ON gu."Id" = paired.giver_id
LEFT JOIN META_KAGGLE.META_KAGGLE.USERS ru
       ON ru."Id" = paired.receiver_id
QUALIFY ROW_NUMBER() OVER (ORDER BY votes_given DESC, votes_returned DESC) = 1;