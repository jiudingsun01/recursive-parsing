WITH base_comments AS (                         /* comments ≥ 2014 that mention a SO question */
    SELECT "time" AS time_sec,
           "text"
    FROM STACKOVERFLOW_PLUS.HACKERNEWS."COMMENTS"
    WHERE "time" >= 1388534400
      AND "text" ILIKE '%stackoverflow.com/questions/%'

    UNION ALL
    SELECT "time", "text"
    FROM STACKOVERFLOW_PLUS.HACKERNEWS."FULL_201510"
    WHERE "time" >= 1388534400
      AND "text" ILIKE '%stackoverflow.com/questions/%'

    UNION ALL
    SELECT "time", "text"
    FROM STACKOVERFLOW_PLUS.HACKERNEWS."FULL_PARTITIONED"
    WHERE "time" >= 1388534400
      AND "text" ILIKE '%stackoverflow.com/questions/%'

    UNION ALL
    SELECT "time", "text"
    FROM STACKOVERFLOW_PLUS.HACKERNEWS."COMMENTSV2"
    WHERE "time" >= 1388534400
      AND "text" ILIKE '%stackoverflow.com/questions/%'

    UNION ALL
    SELECT "time", "text"
    FROM STACKOVERFLOW_PLUS.HACKERNEWS."FULL_PARTITION_EXTRA"
    WHERE "time" >= 1388534400
      AND "text" ILIKE '%stackoverflow.com/questions/%'

    UNION ALL
    SELECT "time", "text"
    FROM STACKOVERFLOW_PLUS.HACKERNEWS."COMMENTS_CONVOLUTION"
    WHERE "time" >= 1388534400
      AND "text" ILIKE '%stackoverflow.com/questions/%'
),                                                          /* extract first question-id mentioned */
mentions AS (
    SELECT TO_NUMBER(
               REGEXP_SUBSTR("text",
                             'stackoverflow\\.com/questions/(\\d+)',
                             1, 1, 'e', 1)
           ) AS question_id
    FROM base_comments
),                                                          /* count mentions per question */
question_counts AS (
    SELECT question_id,
           COUNT(*) AS mention_cnt
    FROM mentions
    WHERE question_id IS NOT NULL
    GROUP BY question_id
),                                                          /* explode tags & aggregate counts */
tag_counts AS (
    SELECT  tag.value::string          AS tag,
            SUM(qc.mention_cnt)        AS total_mentions
    FROM question_counts               qc
    JOIN STACKOVERFLOW_PLUS.STACKOVERFLOW."POSTS_QUESTIONS" q
         ON q."id" = qc.question_id
    ,    LATERAL FLATTEN(INPUT => SPLIT(q."tags", '|')) tag
    WHERE tag.value IS NOT NULL
      AND tag.value <> ''
    GROUP BY tag.value
)
SELECT tag,
       total_mentions
FROM tag_counts
ORDER BY total_mentions DESC
LIMIT 10;