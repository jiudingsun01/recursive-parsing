WITH general_forum AS (
    SELECT "Id" AS general_id
    FROM META_KAGGLE.META_KAGGLE.FORUMS
    WHERE "Title" = 'General'
),
sub_forums AS (
    SELECT f."Id"        AS forum_id,
           f."Title"     AS parent_forum_title
    FROM META_KAGGLE.META_KAGGLE.FORUMS f
    JOIN general_forum g
      ON f."ParentForumId" = g.general_id
),
topic_base AS (
    SELECT t."Id"            AS topic_id,
           t."CreationDate",
           t."Title",
           COALESCE(t."TotalViews", 0) AS total_views,
           sf.parent_forum_title
    FROM META_KAGGLE.META_KAGGLE.FORUMTOPICS t
    JOIN sub_forums sf
      ON t."ForumId" = sf.forum_id
),
message_counts AS (
    SELECT m."ForumTopicId"                                     AS topic_id,
           COUNT(*)                                             AS reply_count,
           COUNT(DISTINCT COALESCE(m."PostUserId", -1))         AS distinct_user_replies
    FROM META_KAGGLE.META_KAGGLE.FORUMMESSAGES m
    GROUP BY m."ForumTopicId"
),
upvote_counts AS (
    SELECT fm."ForumTopicId"            AS topic_id,
           COUNT(fv."Id")               AS total_upvotes
    FROM META_KAGGLE.META_KAGGLE.FORUMMESSAGES fm
    LEFT JOIN META_KAGGLE.META_KAGGLE.FORUMMESSAGEVOTES fv
           ON fv."ForumMessageId" = fm."Id"
    GROUP BY fm."ForumTopicId"
)
SELECT
    tb."CreationDate",
    tb."Title",
    tb.parent_forum_title,
    COALESCE(mc.reply_count, 0)            AS reply_count,
    COALESCE(mc.distinct_user_replies, 0)  AS distinct_user_replies,
    COALESCE(uc.total_upvotes, 0)          AS total_upvotes,
    tb.total_views                         AS total_views
FROM topic_base tb
LEFT JOIN message_counts mc  ON tb.topic_id = mc.topic_id
LEFT JOIN upvote_counts  uc  ON tb.topic_id = uc.topic_id
ORDER BY tb."CreationDate" ASC
LIMIT 5;