WITH combined AS (   -- harvest SO question IDs referenced in 2014-onward HN comments
    --------------------------------------------------------------------------
    SELECT
        TRY_TO_NUMBER(
            REGEXP_SUBSTR("text",
                          'stackoverflow\\.com/questions/(\\d+)',
                          1, 1, 'e', 1)
        ) AS question_id
    FROM STACKOVERFLOW_PLUS.HACKERNEWS.COMMENTSV2
    WHERE "time" >= 1388534400            -- ≥ 2014-01-01
      AND "text" ILIKE '%stackoverflow.com/questions/%'

    UNION ALL
    SELECT
        TRY_TO_NUMBER(
            REGEXP_SUBSTR("text",
                          'stackoverflow\\.com/questions/(\\d+)',
                          1, 1, 'e', 1)
        )
    FROM STACKOVERFLOW_PLUS.HACKERNEWS.FULL_PARTITION_EXTRA
    WHERE "time" >= 1388534400
      AND "text" ILIKE '%stackoverflow.com/questions/%'

    UNION ALL
    SELECT
        TRY_TO_NUMBER(
            REGEXP_SUBSTR("text",
                          'stackoverflow\\.com/questions/(\\d+)',
                          1, 1, 'e', 1)
        )
    FROM STACKOVERFLOW_PLUS.HACKERNEWS.COMMENTS_CONVOLUTION
    WHERE "time" >= 1388534400
      AND "text" ILIKE '%stackoverflow.com/questions/%'

    UNION ALL
    SELECT
        TRY_TO_NUMBER(
            REGEXP_SUBSTR("text",
                          'stackoverflow\\.com/questions/(\\d+)',
                          1, 1, 'e', 1)
        )
    FROM STACKOVERFLOW_PLUS.HACKERNEWS.COMMENTS
    WHERE "time" >= 1388534400
      AND "text" ILIKE '%stackoverflow.com/questions/%'
),
question_mentions AS (   -- count mentions per Stack Overflow question
    SELECT
        question_id,
        COUNT(*) AS mention_count
    FROM combined
    WHERE question_id IS NOT NULL
    GROUP BY question_id
),
tag_expansion AS (       -- explode the tag list of each mentioned question
    SELECT
        tag_tbl.value::string      AS tag,
        qm.mention_count
    FROM question_mentions        qm
    JOIN STACKOVERFLOW_PLUS.STACKOVERFLOW.POSTS_QUESTIONS q
          ON q."id" = qm.question_id
    ,   LATERAL SPLIT_TO_TABLE(q."tags", '|') AS tag_tbl
)
-- aggregate to find the 10 most-mentioned tags
SELECT
    tag,
    SUM(mention_count) AS total_mentions
FROM tag_expansion
GROUP BY tag
ORDER BY total_mentions DESC
LIMIT 10;