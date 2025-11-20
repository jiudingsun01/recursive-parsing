WITH general_forum AS (
    SELECT "Id"
    FROM META_KAGGLE.META_KAGGLE.FORUMS
    WHERE "Title" = 'General'
),
sub_forums AS (
    SELECT f."Id",
           f."Title" AS "ParentForumTitle"
    FROM META_KAGGLE.META_KAGGLE.FORUMS f
    JOIN general_forum g
      ON f."ParentForumId" = g."Id"
),
topics AS (
    SELECT t."Id",
           t."CreationDate",
           t."Title"                AS "TopicTitle",
           sf."ParentForumTitle",
           COALESCE(t."TotalViews", 0) AS "TotalViews"
    FROM META_KAGGLE.META_KAGGLE.FORUMTOPICS t
    JOIN sub_forums sf
      ON t."ForumId" = sf."Id"
)
SELECT
    TO_TIMESTAMP_NTZ("CreationDate" / 1000000)  AS "CreationDate",
    "TopicTitle"                                AS "Title",
    "ParentForumTitle",
    COUNT(fm."Id")                              AS "ReplyCount",
    COUNT(DISTINCT fm."PostUserId")             AS "DistinctUserRepliesCount",
    COUNT(fmv."Id")                             AS "TotalUpvotes",
    "TotalViews"
FROM topics t
LEFT JOIN META_KAGGLE.META_KAGGLE.FORUMMESSAGES fm
       ON fm."ForumTopicId" = t."Id"
LEFT JOIN META_KAGGLE.META_KAGGLE.FORUMMESSAGEVOTES fmv
       ON fmv."ForumMessageId" = fm."Id"
GROUP BY
    "CreationDate",
    "TopicTitle",
    "ParentForumTitle",
    "TotalViews"
ORDER BY
    "CreationDate" ASC
LIMIT 5;