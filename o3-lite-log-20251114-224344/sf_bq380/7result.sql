WITH
    received AS (
        SELECT
            "ToUserId"      AS "UserId",
            COUNT(DISTINCT "Id") AS "ReceivedVotes"
        FROM META_KAGGLE.META_KAGGLE.FORUMMESSAGEVOTES
        WHERE "ToUserId" IS NOT NULL
        GROUP BY "ToUserId"
    ),
    given AS (
        SELECT
            "FromUserId"    AS "UserId",
            COUNT(DISTINCT "Id") AS "GivenVotes"
        FROM META_KAGGLE.META_KAGGLE.FORUMMESSAGEVOTES
        WHERE "FromUserId" IS NOT NULL
        GROUP BY "FromUserId"
    )
SELECT
    u."UserName",
    r."ReceivedVotes",
    COALESCE(g."GivenVotes", 0) AS "GivenVotes"
FROM received r
LEFT JOIN given g
       ON r."UserId" = g."UserId"
LEFT JOIN META_KAGGLE.META_KAGGLE.USERS u
       ON r."UserId" = u."Id"
ORDER BY r."ReceivedVotes" DESC
LIMIT 3;