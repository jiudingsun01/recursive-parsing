-- Find the highest number of answers on any Python-2-only question
WITH top_q AS (
  -- Pull the 100 000 questions with the most answers (scans only id and answer_count)
  SELECT id, answer_count
  FROM `bigquery-public-data.stackoverflow.posts_questions`
  WHERE answer_count IS NOT NULL
  ORDER BY answer_count DESC
  LIMIT 100000
)
SELECT
  MAX(q.answer_count) AS max_answers
FROM
  `bigquery-public-data.stackoverflow.posts_questions` AS q
JOIN
  top_q USING (id)
WHERE
  -- keep Python-2 questions …
  REGEXP_CONTAINS(q.tags, r'(^|\|)python-2(\.[0-9]+)?(\||$)')
  -- …that do NOT mention any Python-3 tag
  AND NOT REGEXP_CONTAINS(q.tags, r'(^|\|)python-3(\.[0-9]+)?(\||$)');