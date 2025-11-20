WITH general_forum AS (
    SELECT "Id"
    FROM META_KAGGLE.META_KAGGLE.FORUMS
    WHERE "Title" = 'General'
),
sub_forums AS (
    SELECT f_sub."Id",
           f_sub."Title"
    FROM META_KAGGLE.META_KAGGLE.FORUMS f_sub
    JOIN general_forum gf
      ON f_sub."ParentForumId" = gf."Id"
),
topic_stats AS (
    SELECT
        ft."Id"                                              AS topic_id,
        TO_TIMESTAMP_LTZ(ft."CreationDate" / 1000000)        AS creation_ts,
        ft."Title"                                           AS topic_title,
        sf."Title"                                           AS parent_forum_title,
        COALESCE(COUNT(fm."Id"), 0)                          AS reply_count,
        COALESCE(COUNT(DISTINCT fm."PostUserId"), 0)         AS distinct_user_replies_count,
        COALESCE(SUM(CASE WHEN fmv."Id" IS NOT NULL THEN 1 ELSE 0 END), 0) AS total_upvotes,
        COALESCE(ft."TotalViews", 0)                         AS total_views
    FROM META_KAGGLE.META_KAGGLE.FORUMTOPICS ft
    JOIN sub_forums sf
      ON ft."ForumId" = sf."Id"
    LEFT JOIN META_KAGGLE.META_KAGGLE.FORUMMESSAGES fm
      ON fm."ForumTopicId" = ft."Id"
    LEFT JOIN META_KAGGLE.META_KAGGLE.FORUMMESSAGEVOTES fmv
      ON fmv."ForumMessageId" = fm."Id"
    GROUP BY
        ft."Id",
        ft."CreationDate",
        ft."Title",
        sf."Title",
        ft."TotalViews"
)
SELECT
    creation_ts::DATE                         AS "Creation_Date",
    topic_title                               AS "Title",
    parent_forum_title                        AS "Parent_Forum_Title",
    reply_count                               AS "Reply_Count",
    distinct_user_replies_count               AS "Distinct_User_Replies_Count",
    total_upvotes                             AS "Total_Upvotes",
    total_views                               AS "Total_Views"
FROM topic_stats
ORDER BY creation_ts
FETCH FIRST 5 ROWS ONLY;