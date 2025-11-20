SELECT
  MAX(answer_count) AS highest_python2_answer_count
FROM
  `bigquery-public-data.stackoverflow.posts_questions`
WHERE
  tags LIKE '%python-2%'      -- includes tags such as python-2, python-2.x, python-2.7, etc.
  AND tags NOT LIKE '%python-3%'   -- excludes any questions mentioning Python 3
  AND answer_count IS NOT NULL;    -- only consider questions that list an answer count