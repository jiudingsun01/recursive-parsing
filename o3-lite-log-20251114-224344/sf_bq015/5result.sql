WITH comments_union AS (  -- all Hacker News comments on or after 2014-01-01
    SELECT "text"
    FROM STACKOVERFLOW_PLUS.HACKERNEWS."COMMENTS"
    WHERE "time" >= 1388534400        -- 2014-01-01
    UNION ALL
    SELECT "text"
    FROM STACKOVERFLOW_PLUS.HACKERNEWS."COMMENTSV2"
    WHERE "time" >= 1388534400
    UNION ALL
    SELECT "text"
    FROM STACKOVERFLOW_PLUS.HACKERNEWS."FULL_201510"
    WHERE "type" = 'comment' AND "time" >= 1388534400
    UNION ALL
    SELECT "text"
    FROM STACKOVERFLOW_PLUS.HACKERNEWS."FULL_PARTITIONED"
    WHERE "type" = 'comment' AND "time" >= 1388534400
    UNION ALL
    SELECT "text"
    FROM STACKOVERFLOW_PLUS.HACKERNEWS."FULL_PARTITION_EXTRA"
    WHERE "type" = 'comment' AND "time" >= 1388534400
    UNION ALL
    SELECT "text"
    FROM STACKOVERFLOW_PLUS.HACKERNEWS."COMMENTS_CONVOLUTION"
    WHERE "type" = 'comment' AND "time" >= 1388534400
),

so_refs AS (   -- extract Stack Overflow question ids from comment text
    SELECT
        TO_NUMBER(
            REGEXP_SUBSTR(
                "text",
                'stackoverflow\\.com/(questions|q)/([0-9]+)',   -- capture groups
                1, 1, 'e', 2                                    -- group 2 = id
            )
        ) AS question_id
    FROM comments_union
    WHERE REGEXP_SUBSTR(
              "text",
              'stackoverflow\\.com/(questions|q)/([0-9]+)',
              1, 1, 'e', 2
          ) IS NOT NULL
),

question_mentions AS ( -- count mentions per question
    SELECT
        question_id,
        COUNT(*) AS mention_count
    FROM so_refs
    WHERE question_id IS NOT NULL
    GROUP BY question_id
),

tags_split AS (        -- explode tag strings of referenced questions
    SELECT
        tag_elem.value::string AS tag,
        qm.mention_count
    FROM question_mentions AS qm
    JOIN STACKOVERFLOW_PLUS.STACKOVERFLOW."POSTS_QUESTIONS" AS pq
          ON pq."id" = qm.question_id
    , LATERAL FLATTEN(input => SPLIT(pq."tags", '|')) AS tag_elem
    WHERE pq."tags" IS NOT NULL
)

SELECT
    tag,
    SUM(mention_count) AS total_mentions
FROM tags_split
GROUP BY tag
ORDER BY total_mentions DESC
LIMIT 10;