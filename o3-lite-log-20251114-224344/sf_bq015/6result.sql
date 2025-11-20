WITH hn_comments AS (
    /* All Hacker News comments on or after 2014-01-01 (Unix epoch 1388534400) */
    SELECT "id" AS comment_id,
           "text"
    FROM STACKOVERFLOW_PLUS.HACKERNEWS."COMMENTSV2"
    WHERE "time" >= 1388534400

    UNION ALL
    SELECT "id",
           "text"
    FROM STACKOVERFLOW_PLUS.HACKERNEWS."FULL_PARTITION_EXTRA"
    WHERE "time" >= 1388534400
      AND "type" = 'comment'

    UNION ALL
    SELECT "id",
           "text"
    FROM STACKOVERFLOW_PLUS.HACKERNEWS."COMMENTS"
    WHERE "time" >= 1388534400

    UNION ALL
    SELECT "id",
           "text"
    FROM STACKOVERFLOW_PLUS.HACKERNEWS."COMMENTS_CONVOLUTION"
    WHERE "time" >= 1388534400
      AND "type" = 'comment'
),
extracted_ids AS (
    /* Extract Stack Overflow question IDs referenced in comments */
    SELECT
        comment_id,
        TRY_TO_NUMBER(
            REGEXP_SUBSTR(
                "text",
                'stackoverflow\\.com/(questions|q)/([0-9]+)',   -- capture path & id
                1,                                              -- start position
                1,                                              -- first occurrence
                'e',                                            -- enable extract
                2                                               -- return 2nd capture group (the id)
            )
        ) AS question_id
    FROM hn_comments
),
question_mentions AS (
    /* Count mentions per question */
    SELECT
        question_id,
        COUNT(*) AS mention_cnt
    FROM extracted_ids
    WHERE question_id IS NOT NULL
    GROUP BY question_id
),
question_tags AS (
    /* Attach tag strings from Stack Overflow questions */
    SELECT
        qm.question_id,
        qm.mention_cnt,
        pq."tags"
    FROM question_mentions qm
    JOIN STACKOVERFLOW_PLUS.STACKOVERFLOW."POSTS_QUESTIONS" pq
      ON pq."id" = qm.question_id
    WHERE pq."tags" IS NOT NULL
),
tag_expanded AS (
    /* Split tag strings into individual tags */
    SELECT
        LOWER(TRIM(f.value)) AS tag,
        qm.mention_cnt
    FROM question_tags qm,
         LATERAL FLATTEN(input => SPLIT(qm."tags", '|')) f
)
SELECT
    tag,
    SUM(mention_cnt) AS total_mentions
FROM tag_expanded
GROUP BY tag
ORDER BY total_mentions DESC
LIMIT 10;