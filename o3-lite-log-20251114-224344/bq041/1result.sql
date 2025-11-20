WITH new_users AS (
  -- all users who signed-up in 2021
  SELECT
    id AS user_id,
    creation_date
  FROM `bigquery-public-data.stackoverflow.users`
  WHERE creation_date >= '2021-01-01' 
    AND creation_date <  '2022-01-01'
),
user_first_question AS (
  -- first question asked within 30 days of sign-up
  SELECT
    u.user_id,
    MIN(pq.creation_date) AS first_question_date
  FROM new_users AS u
  JOIN `bigquery-public-data.stackoverflow.posts_questions` AS pq
        ON pq.owner_user_id = u.user_id
  WHERE pq.creation_date BETWEEN u.creation_date 
                             AND TIMESTAMP_ADD(u.creation_date, INTERVAL 30 DAY)
  GROUP BY u.user_id
),
user_answer_after_question AS (
  -- answers posted within 30 days after the first question (for users who asked within 30 days)
  SELECT DISTINCT
    q.user_id
  FROM user_first_question AS q
  JOIN `bigquery-public-data.stackoverflow.posts_answers` AS pa
        ON pa.owner_user_id = q.user_id
  WHERE pa.creation_date BETWEEN q.first_question_date
                             AND TIMESTAMP_ADD(q.first_question_date, INTERVAL 30 DAY)
)

SELECT
  FORMAT_TIMESTAMP('%Y-%m', u.creation_date)                           AS month,
  COUNT(*)                                                             AS total_new_users,
  ROUND(
    100 * SAFE_DIVIDE(SUM(CASE WHEN q.user_id IS NOT NULL THEN 1 END), COUNT(*))
  ,4)                                                                  AS pct_with_question_30d,
  ROUND(
    100 * SAFE_DIVIDE(
          SUM(CASE WHEN qa.user_id IS NOT NULL THEN 1 END),
          SUM(CASE WHEN q.user_id IS NOT NULL THEN 1 END)
    )
  ,4)                                                                  AS pct_of_those_who_then_answered_30d
FROM new_users AS u
LEFT JOIN user_first_question        AS q  ON q.user_id  = u.user_id
LEFT JOIN user_answer_after_question AS qa ON qa.user_id = u.user_id
GROUP BY month
ORDER BY month;