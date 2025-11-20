WITH "GENERAL_FORUM" AS (
    SELECT "Id"
    FROM META_KAGGLE.META_KAGGLE."FORUMS"
    WHERE UPPER("Title") = 'GENERAL'
),
"SUB_FORUMS" AS (
    SELECT "Id", "ParentForumId"
    FROM META_KAGGLE.META_KAGGLE."FORUMS"
    WHERE "ParentForumId" IN (SELECT "Id" FROM "GENERAL_FORUM")
),
"MESSAGE_STATS" AS (
    SELECT 
        "ForumTopicId",
        COUNT(*)                                     AS "ReplyCount",
        COUNT(DISTINCT COALESCE("PostUserId", -1))   AS "DistinctUserRepliesCount"
    FROM META_KAGGLE.META_KAGGLE."FORUMMESSAGES"
    GROUP BY "ForumTopicId"
),
"UPVOTE_STATS" AS (
    SELECT 
        FM."ForumTopicId",
        COUNT(*) AS "TotalUpvotes"
    FROM META_KAGGLE.META_KAGGLE."FORUMMESSAGES" FM
    JOIN META_KAGGLE.META_KAGGLE."FORUMMESSAGEVOTES" FV
         ON FV."ForumMessageId" = FM."Id"
    GROUP BY FM."ForumTopicId"
)
SELECT
    TO_TIMESTAMP("FT"."CreationDate"/1000000)               AS "CreationDate",
    COALESCE("FT"."Title", '')                              AS "Title",
    'General'                                               AS "ParentForumTitle",
    COALESCE(MS."ReplyCount", 0)                            AS "ReplyCount",
    COALESCE(MS."DistinctUserRepliesCount", 0)              AS "DistinctUserRepliesCount",
    COALESCE(US."TotalUpvotes", 0)                          AS "TotalUpvotes",
    COALESCE("FT"."TotalViews", 0)                          AS "TotalViews"
FROM META_KAGGLE.META_KAGGLE."FORUMTOPICS"  FT
JOIN "SUB_FORUMS" SF
     ON SF."Id" = FT."ForumId"
LEFT JOIN "MESSAGE_STATS" MS
     ON MS."ForumTopicId" = FT."Id"
LEFT JOIN "UPVOTE_STATS" US
     ON US."ForumTopicId" = FT."Id"
ORDER BY FT."CreationDate" ASC
LIMIT 5;