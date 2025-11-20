WITH pair_counts AS (    /* count DISTINCT votes one user gave another */
    SELECT
        "FromUserId"  AS "giver_id",
        "ToUserId"    AS "receiver_id",
        COUNT(DISTINCT "Id") AS "votes_given"
    FROM META_KAGGLE.META_KAGGLE.FORUMMESSAGEVOTES
    GROUP BY
        "FromUserId",
        "ToUserId"
),

paired AS (              /* attach reverse-direction (returned) votes */
    SELECT
        pc."giver_id",
        pc."receiver_id",
        pc."votes_given",
        COALESCE(rc."votes_given", 0) AS "votes_returned"
    FROM pair_counts pc
    LEFT JOIN pair_counts rc
           ON  rc."giver_id"    = pc."receiver_id"
           AND rc."receiver_id" = pc."giver_id"
),

ranked AS (              /* pick pair with most received, then most returned */
    SELECT
        *,
        ROW_NUMBER() OVER (
            ORDER BY
                "votes_given"   DESC,
                "votes_returned" DESC
        ) AS rn
    FROM paired
)

SELECT
    COALESCE(u_from."UserName",   CONCAT('User_', r."giver_id"))    AS "FromUser",
    COALESCE(u_to."UserName",     CONCAT('User_', r."receiver_id")) AS "ToUser",
    r."votes_given"    AS "Upvotes_From_To",
    r."votes_returned" AS "Upvotes_To_From"
FROM ranked r
LEFT JOIN META_KAGGLE.META_KAGGLE.USERS u_from
       ON u_from."Id" = r."giver_id"
LEFT JOIN META_KAGGLE.META_KAGGLE.USERS u_to
       ON u_to."Id" = r."receiver_id"
WHERE r.rn = 1;