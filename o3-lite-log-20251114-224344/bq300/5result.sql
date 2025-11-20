WITH top_counts AS (
  -- get the 100 highest distinct answer counts to minimize the rows
  SELECT answer_count
  FROM `bigquery-public-data.stackoverflow.posts_questions`
  GROUP BY answer_count
  ORDER BY answer_count DESC
  LIMIT 100
)
SELECT
  MAX(p.answer_count) AS max_answers_for_python2
FROM
  `bigquery-public-data.stackoverflow.posts_questions` AS p
JOIN
  top_counts  -- only keep questions whose answer_count is among the top 100 values
ON
  p.answer_count = top_counts.answer_count
WHERE
  -- include Python-2-specific questions
  REGEXP_CONTAINS(p.tags, r'(^|\|)python-2(\.[0-9x]+)?($|\|)')
  -- exclude anything mentioning Python 3
  AND NOT REGEXP_CONTAINS(p.tags, r'(^|\|)python-3(\.[0-9x]+)?($|\|)')
  AND p.answer_count IS NOT NULL