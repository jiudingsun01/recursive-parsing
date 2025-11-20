WITH hn_comments AS (   -- combine all HN comment‐type tables
    SELECT "text", "time" AS time_sec
    FROM STACKOVERFLOW_PLUS.HACKERNEWS."COMMENTSV2"
    UNION ALL
    SELECT "text", "time" AS time_sec
    FROM STACKOVERFLOW_PLUS.HACKERNEWS."FULL_PARTITION_EXTRA"
    UNION ALL
    SELECT "text", "time" AS time_sec
    FROM STACKOVERFLOW_PLUS.HACKERNEWS."COMMENTS"
    UNION ALL
    SELECT "text", "time" AS time_sec
    FROM STACKOVERFLOW_PLUS.HACKERNEWS."COMMENTS_CONVOLUTION"
),
/* Extract first Stack Overflow question id mentioned in each comment on/after 2014-01-01 */
extracted_ids AS (
    SELECT
        TO_NUMBER(
            REGEXP_SUBSTR(
                c."text",
                'stackoverflow\\.com/(questions|q)/([0-9]+)',  -- match SO question URLs
                1,     -- start position
                1,     -- first occurrence
                'c',   -- case-sensitive
                2      -- return the 2nd capture group (the numeric id)
            )
        ) AS question_id
    FROM hn_comments c
    WHERE c.time_sec >= 1388534400          -- epoch seconds for 2014-01-01
),
/* keep only valid ids and count mentions */
question_counts AS (
    SELECT question_id, COUNT(*) AS mention_cnt
    FROM extracted_ids
    WHERE question_id IS NOT NULL
    GROUP BY question_id
),
/* join to Stack Overflow questions to obtain their tag strings */
question_tags AS (
    SELECT qc.mention_cnt,
           pq."tags"
    FROM question_counts qc
    JOIN STACKOVERFLOW_PLUS.STACKOVERFLOW."POSTS_QUESTIONS" pq
         ON pq."id" = qc.question_id
    WHERE pq."tags" IS NOT NULL
),
/* explode tags and aggregate mention counts per tag */
tag_counts AS (
    SELECT
        LOWER(TRIM(tag_part.value::string)) AS tag,
        SUM(mention_cnt)                    AS total_mentions
    FROM question_tags,
         LATERAL SPLIT_TO_TABLE("tags", '|') AS tag_part
    GROUP BY tag
)
/* return top 10 tags */
SELECT tag,
       total_mentions
FROM tag_counts
ORDER BY total_mentions DESC
LIMIT 10;