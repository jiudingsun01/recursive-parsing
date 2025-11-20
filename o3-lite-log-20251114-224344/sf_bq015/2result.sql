WITH commented_questions AS (
    /* Extract Stack Overflow question ids mentioned in Hacker News comments since 2014-01-01 */
    SELECT
        TRY_TO_NUMBER(
            REGEXP_SUBSTR(
                "text",
                'stackoverflow\\.com/(questions|q)/([0-9]+)',  -- capture SO question id
                1,        -- start position
                1,        -- first occurrence
                'i',      -- case-insensitive
                2         -- return 2nd capture group → the numeric id
            )
        ) AS question_id
    FROM STACKOVERFLOW_PLUS.HACKERNEWS.COMMENTS
    WHERE "time" >= 1388534400            -- epoch seconds for 2014-01-01
), question_mentions AS (
    /* Count how many times each question was referenced */
    SELECT
        question_id,
        COUNT(*) AS mention_count
    FROM commented_questions
    WHERE question_id IS NOT NULL
    GROUP BY question_id
), tag_mentions AS (
    /* Join to Stack Overflow questions, split tag strings, and keep mention counts */
    SELECT
        LOWER(TRIM(f.value::string)) AS tag,
        qm.mention_count
    FROM question_mentions qm
    JOIN STACKOVERFLOW_PLUS.STACKOVERFLOW.POSTS_QUESTIONS pq
          ON pq."id" = qm.question_id
    , LATERAL FLATTEN(input => SPLIT(pq."tags", '|')) f
    WHERE pq."tags" IS NOT NULL
)
/* Aggregate mentions per tag and return top 10 */
SELECT
    tag,
    SUM(mention_count) AS total_mentions
FROM tag_mentions
GROUP BY tag
ORDER BY total_mentions DESC, tag
LIMIT 10;