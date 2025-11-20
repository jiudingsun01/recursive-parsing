WITH new_users AS (
  -- every user who signed-up in 2021
  SELECT
    id                           AS user_id,
    creation_date                AS user_creation_ts,
    FORMAT_TIMESTAMP('%Y-%m', creation_date) AS month          -- e.g. 2021-07
  FROM `bigquery-public-data.stackoverflow.users`
  WHERE EXTRACT(YEAR FROM creation_date) = 2021
),

first_questions AS (
  -- first question posted within 30 days of sign-up
  SELECT
    u.user_id,
    MIN(q.creation_date) AS first_question_ts
  FROM new_users            AS u
  JOIN `bigquery-public-data.stackoverflow.posts_questions` AS q
        ON q.owner_user_id = u.user_id
       AND q.creation_date BETWEEN u.user_creation_ts
                               AND TIMESTAMP_ADD(u.user_creation_ts, INTERVAL 30 DAY)
  GROUP BY u.user_id
),

answers_after_question AS (
  -- at least one answer posted after the first question and within 30 days of that question
  SELECT DISTINCT q.user_id
  FROM first_questions                     AS q
  JOIN `bigquery-public-data.stackoverflow.posts_answers` AS a
        ON a.owner_user_id = q.user_id
       AND a.creation_date  >  q.first_question_ts
       AND a.creation_date <= TIMESTAMP_ADD(q.first_question_ts, INTERVAL 30 DAY)
),

monthly_stats AS (
  SELECT
    n.month,
    COUNT(*)                                       AS total_new_users,
    COUNT(DISTINCT fq.user_id)                     AS users_with_question,
    COUNT(DISTINCT aa.user_id)                     AS users_with_answer_after_question
  FROM new_users n
  LEFT JOIN first_questions     AS fq ON fq.user_id = n.user_id
  LEFT JOIN answers_after_question AS aa ON aa.user_id = n.user_id
  GROUP BY n.month
)

SELECT
  month,
  total_new_users,
  ROUND(SAFE_DIVIDE(users_with_question , total_new_users)*100, 4) AS pct_new_users_with_question_within_30_days,
  ROUND(SAFE_DIVIDE(users_with_answer_after_question , users_with_question)*100, 4)
      AS pct_question_askers_with_answer_within_30_days
FROM monthly_stats
ORDER BY month;