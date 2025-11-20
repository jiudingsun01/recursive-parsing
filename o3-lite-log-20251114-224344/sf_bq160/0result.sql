WITH general_forum AS (   -- parent forum titled "General"
    SELECT "Id"
    FROM META_KAGGLE.META_KAGGLE."FORUMS"
    WHERE "Title" = 'General'
),
sub_forums AS (           -- direct children of "General"
    SELECT f."Id"
    FROM META_KAGGLE.META_KAGGLE."FORUMS" f
    JOIN general_forum g
      ON f."ParentForumId" = g."Id"
),
topics AS (               -- topics that live in any sub-forum of "General"
    SELECT
        t."Id",
        t."Title",
        COALESCE(t."TotalViews",0)                    AS "TotalViews",
        TO_DATE(TO_TIMESTAMP_LTZ(t."CreationDate"/1000000)) AS "CreationDate"
    FROM META_KAGGLE.META_KAGGLE."FORUMTOPICS" t
    WHERE t."ForumId" IN (SELECT "Id" FROM sub_forums)
),
message_stats AS (        -- replies & distinct users per topic
    SELECT
        m."ForumTopicId"                               AS topic_id,
        COUNT(*)                                       AS "ReplyCount",
        COUNT(DISTINCT COALESCE(m."PostUserId",-1))    AS "DistinctUserReplies"
    FROM META_KAGGLE.META_KAGGLE."FORUMMESSAGES" m
    GROUP BY m."ForumTopicId"
),
upvote_stats AS (         -- total up-votes per topic
    SELECT
        m."ForumTopicId"           AS topic_id,
        COUNT(v."Id")              AS "TotalUpvotes"
    FROM META_KAGGLE.META_KAGGLE."FORUMMESSAGES"       m
    LEFT JOIN META_KAGGLE.META_KAGGLE."FORUMMESSAGEVOTES" v
           ON v."ForumMessageId" = m."Id"
    GROUP BY m."ForumTopicId"
)
SELECT
    t."CreationDate",
    t."Title",
    'General'                                AS "ParentForumTitle",
    COALESCE(ms."ReplyCount",0)              AS "ReplyCount",
    COALESCE(ms."DistinctUserReplies",0)     AS "DistinctUserReplies",
    COALESCE(us."TotalUpvotes",0)            AS "TotalUpvotes",
    t."TotalViews"                           AS "TotalViews"
FROM topics t
LEFT JOIN message_stats ms ON t."Id" = ms.topic_id
LEFT JOIN upvote_stats  us ON t."Id" = us.topic_id
ORDER BY t."CreationDate"
LIMIT 5;