WITH
/* parent “General” forum */
"GENERAL_FORUM" AS (
    SELECT "Id", "Title"
    FROM META_KAGGLE.META_KAGGLE.FORUMS
    WHERE LOWER("Title") = 'general'
    LIMIT 1
),

/* all sub-forums that live directly under “General” */
"SUB_FORUMS" AS (
    SELECT F."Id"                AS "SubForumId",
           F."Title"             AS "SubForumTitle",
           GF."Title"            AS "ParentForumTitle"
    FROM META_KAGGLE.META_KAGGLE.FORUMS F
    JOIN "GENERAL_FORUM" GF
      ON F."ParentForumId" = GF."Id"
),

/* reply & distinct-user counts for every topic */
"TOPIC_MESSAGES" AS (
    SELECT FM."ForumTopicId"                            AS "TopicId",
           COUNT(*)                                     AS "ReplyCount",
           COUNT(DISTINCT COALESCE(FM."PostUserId",-1)) AS "DistinctUserReplies"
    FROM META_KAGGLE.META_KAGGLE.FORUMMESSAGES FM
    GROUP BY FM."ForumTopicId"
),

/* up-vote totals for every topic */
"TOPIC_UPVOTES" AS (
    SELECT FM."ForumTopicId" AS "TopicId",
           COUNT(FMV."Id")   AS "TotalUpvotes"
    FROM META_KAGGLE.META_KAGGLE.FORUMMESSAGES        FM
    LEFT JOIN META_KAGGLE.META_KAGGLE.FORUMMESSAGEVOTES FMV
           ON FMV."ForumMessageId" = FM."Id"
    GROUP BY FM."ForumTopicId"
)

/* assemble the requested result */
SELECT
    TO_TIMESTAMP(FT."CreationDate"/1000000)  AS "CreationDate",
    FT."Title"                               AS "TopicTitle",
    SF."ParentForumTitle"                    AS "ParentForumTitle",
    COALESCE(TM."ReplyCount",0)              AS "ReplyCount",
    COALESCE(TM."DistinctUserReplies",0)     AS "DistinctUserReplies",
    COALESCE(TU."TotalUpvotes",0)            AS "TotalUpvotes",
    COALESCE(FT."TotalViews",0)              AS "TotalViews"
FROM META_KAGGLE.META_KAGGLE.FORUMTOPICS FT
JOIN "SUB_FORUMS"  SF ON FT."ForumId" = SF."SubForumId"
LEFT JOIN "TOPIC_MESSAGES" TM ON TM."TopicId" = FT."Id"
LEFT JOIN "TOPIC_UPVOTES"  TU ON TU."TopicId" = FT."Id"
ORDER BY FT."CreationDate" ASC
LIMIT 5;