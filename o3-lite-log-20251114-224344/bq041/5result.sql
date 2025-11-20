WITH new_users AS (
  -- all users who signed-up in 2021
  SELECT
    id                               AS user_id,
    creation_date                    AS signup_ts,
    DATE_TRUNC(DATE(creation_date), MONTH) AS signup_month
  FROM `bigquery-public-data.stackoverflow.users`
  WHERE EXTRACT(YEAR FROM creation_date) = 2021
),

first_questions AS (
  -- first question posted within 30 days of sign-up
  SELECT
    u.user_id,
    MIN(q.creation_date) AS first_question_ts
  FROM new_users AS u
  JOIN `bigquery-public-data.stackoverflow.posts_questions` AS q
    ON q.owner_user_id = u.user_id
   AND q.creation_date BETWEEN u.signup_ts
                           AND TIMESTAMP_ADD(u.signup_ts, INTERVAL 30 DAY)
  GROUP BY u.user_id
),

answers_after_first_q AS (
  -- answers posted after (not on) the first question
  -- and within 30 days of that first question
  SELECT DISTINCT a.owner_user_id AS user_id
  FROM `bigquery-public-data.stackoverflow.posts_answers` AS a
  JOIN first_questions AS fq
    ON a.owner_user_id = fq.user_id
   AND a.creation_date >  fq.first_question_ts
   AND a.creation_date <= TIMESTAMP_ADD(fq.first_question_ts, INTERVAL 30 DAY)
),

per_user_flags AS (
  SELECT
    u.user_id,
    FORMAT_DATE('%Y-%m', u.signup_month)                           AS month,
    IF(fq.user_id IS NOT NULL, 1, 0)                               AS asked_within_30d,
    IF(aa.user_id IS NOT NULL, 1, 0)                               AS answered_after_q
  FROM new_users AS u
  LEFT JOIN first_questions      AS fq ON fq.user_id = u.user_id
  LEFT JOIN answers_after_first_q AS aa ON aa.user_id = u.user_id
)

SELECT
  month,
  COUNT(*)                                           AS total_new_users,
  ROUND(100 * SAFE_DIVIDE(SUM(asked_within_30d), COUNT(*)), 4)        AS pct_with_question_30d,
  ROUND(
        100 * SAFE_DIVIDE(
               SUM(CASE WHEN asked_within_30d = 1 THEN answered_after_q ELSE 0 END),
               NULLIF(SUM(asked_within_30d),0)
             ), 4)                                  AS pct_answer_after_first_q_30d
FROM per_user_flags
GROUP BY month
ORDER BY month;