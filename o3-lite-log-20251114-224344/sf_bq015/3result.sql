WITH hn_comments AS (  -- Hacker News comments (since 2014) containing SO question links
    SELECT "text"
    FROM STACKOVERFLOW_PLUS.HACKERNEWS.COMMENTS
    WHERE "time" >= 1388534400      -- 2014-01-01 UTC
      AND "text" ILIKE '%stackoverflow.com/questions/%'
    UNION ALL
    SELECT "text"
    FROM STACKOVERFLOW_PLUS.HACKERNEWS.COMMENTSV2
    WHERE "time" >= 1388534400
      AND "text" ILIKE '%stackoverflow.com/questions/%'
    UNION ALL
    SELECT "text"
    FROM STACKOVERFLOW_PLUS.HACKERNEWS.COMMENTS_CONVOLUTION
    WHERE "time" >= 1388534400
      AND "text" ILIKE '%stackoverflow.com/questions/%'
),
question_mentions AS (  -- extract first referenced question id from each comment
    SELECT
        TRY_TO_NUMBER(
            REGEXP_SUBSTR("text",
                          'stackoverflow\\.com/questions/([0-9]+)',
                          1, 1, 'e')      -- extract captured digits
        ) AS question_id
    FROM hn_comments
),
filtered_mentions AS (   -- keep valid numeric ids and count mentions
    SELECT question_id,
           COUNT(*) AS mentions
    FROM question_mentions
    WHERE question_id IS NOT NULL
    GROUP BY question_id
),
question_tags AS (       -- join with SO questions to get tag strings
    SELECT fm.question_id,
           fm.mentions,
           q."tags"
    FROM filtered_mentions fm
    JOIN STACKOVERFLOW_PLUS.STACKOVERFLOW.POSTS_QUESTIONS q
      ON q."id" = fm.question_id
    WHERE q."tags" IS NOT NULL
),
tag_totals AS (          -- split tag strings and aggregate by tag
    SELECT
        LOWER(TRIM(value::STRING)) AS tag,
        SUM(mentions)             AS total_mentions
    FROM question_tags,
         LATERAL SPLIT_TO_TABLE("tags", '|')
    GROUP BY tag
)
SELECT tag,
       total_mentions
FROM tag_totals
ORDER BY total_mentions DESC
LIMIT 10;