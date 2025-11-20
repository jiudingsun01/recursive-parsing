SELECT
  MAX(answer_count) AS max_answers_for_python2_question
FROM
  `bigquery-public-data.stackoverflow.posts_questions`
WHERE
  tags LIKE '%python-2%'          -- question tagged for Python 2 (e.g., python-2.x, python-2.7 …)
  AND NOT tags LIKE '%python-3%'  -- exclude any that also mention Python 3
  AND answer_count IS NOT NULL