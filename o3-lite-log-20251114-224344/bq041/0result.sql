WITH new_users AS (
  -- all users that registered in 2021
  SELECT
    id AS user_id,
    creation_date,
    FORMAT_TIMESTAMP('%Y-%m', creation_date) AS month_str
  FROM `bigquery-public-data.stackoverflow.users`
  WHERE creation_date >= '2021-01-01'
    AND creation_date < '2022-01-01'
),

first_question AS (
  -- first question each new user asked within 30 days of sign-up
  SELECT
    u.user_id,
    u.month_str,
    MIN(q.creation_date) AS first_question_date
  FROM new_users AS u
  JOIN `bigquery-public-data.stackoverflow.posts_questions` AS q
    ON q.owner_user_id = u.user_id
   AND q.creation_date BETWEEN u.creation_date 
                           AND TIMESTAMP_ADD(u.creation_date, INTERVAL 30 DAY)
  GROUP BY u.user_id, u.month_str
),

answered_after_question AS (
  -- users who posted an answer after their first question
  SELECT
    fq.user_id,
    fq.month_str
  FROM first_question AS fq
  JOIN `bigquery-public-data.stackoverflow.posts_answers` AS a
    ON a.owner_user_id = fq.user_id
   AND a.creation_date > fq.first_question_date
   AND a.creation_date <= TIMESTAMP_ADD(fq.first_question_date, INTERVAL 30 DAY)
  GROUP BY fq.user_id, fq.month_str
),

monthly_agg AS (
  SELECT
    nu.month_str,
    COUNT(DISTINCT nu.user_id)                                                AS total_new_users,
    COUNT(DISTINCT fq.user_id)                                                AS users_asked_within_30,
    COUNT(DISTINCT aa.user_id)                                                AS users_answered_after_question
  FROM new_users                   AS nu
  LEFT JOIN first_question         AS fq ON fq.user_id = nu.user_id
  LEFT JOIN answered_after_question AS aa ON aa.user_id = nu.user_id
  GROUP BY nu.month_str
)

SELECT
  month_str                                             AS month,
  total_new_users,
  ROUND(SAFE_DIVIDE(users_asked_within_30, total_new_users) * 100, 4) 
                                                       AS pct_asked_question_within_30,
  ROUND(SAFE_DIVIDE(users_answered_after_question, users_asked_within_30) * 100, 4) 
                                                       AS pct_askers_answered_within_30
FROM monthly_agg
ORDER BY month;