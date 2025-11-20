WITH general_forum AS (   -- 1. locate the “General” root forum
    SELECT "Id" AS general_id
    FROM META_KAGGLE.META_KAGGLE.FORUMS
    WHERE "Title" = 'General'
),
sub_forums AS (           -- 2. all forums whose parent is “General”
    SELECT f."Id",
           f."Title"
    FROM META_KAGGLE.META_KAGGLE.FORUMS f
    JOIN general_forum g
      ON f."ParentForumId" = g.general_id
),
messages_agg AS (         -- 3. reply counts & distinct users for every topic
    SELECT m."ForumTopicId"        AS topic_id,
           COUNT(*)                AS reply_count,
           COUNT(DISTINCT m."PostUserId") AS distinct_user_replies_count
    FROM META_KAGGLE.META_KAGGLE.FORUMMESSAGES m
    GROUP BY m."ForumTopicId"
),
votes_agg AS (            -- 4. total up-votes for every topic
    SELECT m."ForumTopicId" AS topic_id,
           COUNT(v."Id")    AS total_upvotes
    FROM META_KAGGLE.META_KAGGLE.FORUMMESSAGES        m
    JOIN META_KAGGLE.META_KAGGLE.FORUMMESSAGEVOTES    v
      ON v."ForumMessageId" = m."Id"
    GROUP BY m."ForumTopicId"
),
topic_base AS (           -- 5. topics that sit inside any “General” sub-forum
    SELECT t."Id",
           t."CreationDate",
           t."Title",
           t."TotalViews",
           sf."Title"       AS parent_forum_title
    FROM META_KAGGLE.META_KAGGLE.FORUMTOPICS t
    JOIN sub_forums sf
      ON t."ForumId" = sf."Id"
)
-- 6. assemble final result
SELECT 
    TO_TIMESTAMP_LTZ("CreationDate" / 1000000)      AS creation_date,
    "Title",
    parent_forum_title,
    COALESCE(ma.reply_count,0)                      AS reply_count,
    COALESCE(ma.distinct_user_replies_count,0)      AS distinct_user_replies_count,
    COALESCE(va.total_upvotes,0)                    AS total_upvotes,
    COALESCE("TotalViews",0)                        AS total_views
FROM topic_base              tb
LEFT JOIN messages_agg  ma ON ma.topic_id = tb."Id"
LEFT JOIN votes_agg     va ON va.topic_id = tb."Id"
ORDER BY tb."CreationDate" ASC
LIMIT 5;