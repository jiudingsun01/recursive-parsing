WITH new_users_2021 AS (
  -- All users that signed-up in 2021
  SELECT
    id                           AS user_id,
    DATE(creation_date)          AS signup_date,
    FORMAT_DATE('%Y-%m', DATE(creation_date)) AS ym
  FROM `bigquery-public-data.stackoverflow.users`
  WHERE EXTRACT(YEAR FROM creation_date) = 2021
),
questions_within_30 AS (
  -- First question asked within 30 days of sign-up
  SELECT
    u.user_id,
    MIN(DATE(q.creation_date)) AS first_question_date
  FROM new_users_2021            AS u
  JOIN `bigquery-public-data.stackoverflow.posts_questions` AS q
    ON q.owner_user_id = u.user_id
   AND DATE(q.creation_date) BETWEEN u.signup_date
                                 AND DATE_ADD(u.signup_date, INTERVAL 30 DAY)
  GROUP BY u.user_id
),
answers_after_question_within_30 AS (
  -- At least one answer posted after that first question and within 30 following days
  SELECT DISTINCT
    q.user_id
  FROM questions_within_30                    AS q
  JOIN `bigquery-public-data.stackoverflow.posts_answers` AS a
    ON a.owner_user_id = q.user_id
   AND DATE(a.creation_date)  > q.first_question_date
   AND DATE(a.creation_date) <= DATE_ADD(q.first_question_date, INTERVAL 30 DAY)
),
aggregated AS (
  SELECT
    u.ym                                        AS month,
    COUNT(*)                                    AS total_new_users,
    COUNTIF(q.user_id IS NOT NULL)              AS users_asked_within_30,
    COUNTIF(ans.user_id IS NOT NULL)            AS users_answered_after_question_within_30
  FROM new_users_2021 AS u
  LEFT JOIN questions_within_30            AS q   ON q.user_id   = u.user_id
  LEFT JOIN answers_after_question_within_30 AS ans ON ans.user_id = u.user_id
  GROUP BY u.ym
)
SELECT
  month,
  total_new_users,
  ROUND(IFNULL(SAFE_DIVIDE(users_asked_within_30, total_new_users), 0) * 100, 4)
      AS pct_asked_question_within_30,
  ROUND(IFNULL(SAFE_DIVIDE(users_answered_after_question_within_30,
                           users_asked_within_30), 0) * 100, 4)
      AS pct_answer_after_question_within_30
FROM aggregated
ORDER BY month;