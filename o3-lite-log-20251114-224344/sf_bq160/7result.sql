WITH
-- 1.  id of the parent forum titled 'General'
general_forum AS (
    SELECT "Id"
    FROM META_KAGGLE.META_KAGGLE.FORUMS
    WHERE "Title" = 'General'
),

-- 2. all direct sub-forums sitting under 'General'
sub_forums AS (
    SELECT f."Id",
           f."Title"
    FROM META_KAGGLE.META_KAGGLE.FORUMS f
    JOIN general_forum g
      ON f."ParentForumId" = g."Id"
),

-- 3. topics that live inside those sub-forums
topic_base AS (
    SELECT t."Id"                       AS topic_id,
           t."Title"                    AS topic_title,
           t."CreationDate"             AS creation_raw,
           COALESCE(t."TotalViews",0)   AS total_views
    FROM META_KAGGLE.META_KAGGLE.FORUMTOPICS t
    JOIN sub_forums sf
      ON t."ForumId" = sf."Id"
),

-- 4. reply count and distinct user count per topic
topic_replies AS (
    SELECT m."ForumTopicId"                           AS topic_id,
           COUNT(*)                                   AS reply_count,
           COUNT(DISTINCT m."PostUserId")             AS distinct_user_replies
    FROM META_KAGGLE.META_KAGGLE.FORUMMESSAGES m
    GROUP BY m."ForumTopicId"
),

-- 5. total up-votes per topic
topic_upvotes AS (
    SELECT m."ForumTopicId"         AS topic_id,
           COUNT(v."Id")            AS total_upvotes
    FROM META_KAGGLE.META_KAGGLE.FORUMMESSAGES m
    LEFT JOIN META_KAGGLE.META_KAGGLE.FORUMMESSAGEVOTES v
           ON v."ForumMessageId" = m."Id"
    GROUP BY m."ForumTopicId"
)

SELECT
    /* convert micro-seconds since epoch to a timestamp */
    TO_TIMESTAMP_NTZ(tb.creation_raw / 1000000)              AS "CreationDate",
    tb.topic_title                                            AS "Title",
    'General'                                                 AS "ParentForumTitle",
    COALESCE(tr.reply_count,0)                                AS "ReplyCount",
    COALESCE(tr.distinct_user_replies,0)                      AS "DistinctUserReplies",
    COALESCE(tu.total_upvotes,0)                              AS "TotalUpvotes",
    tb.total_views                                            AS "TotalViews"
FROM topic_base tb
LEFT JOIN topic_replies  tr ON tr.topic_id = tb.topic_id
LEFT JOIN topic_upvotes  tu ON tu.topic_id = tb.topic_id
ORDER BY tb.creation_raw
LIMIT 5;