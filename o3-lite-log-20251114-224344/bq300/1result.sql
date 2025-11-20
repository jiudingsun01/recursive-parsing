SELECT
  MAX(answer_count) AS highest_answer_count
FROM
  `bigquery-public-data.stackoverflow.posts_questions`
WHERE
  answer_count > 0
  AND REGEXP_CONTAINS(tags,  r'(^|[|])python-2(\.[0-9]+)?([|]|$)')
  AND NOT REGEXP_CONTAINS(tags, r'(^|[|])python-3(\.[0-9]+)?([|]|$)')