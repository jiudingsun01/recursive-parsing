WITH users_2021 AS (
  SELECT
    id                         AS user_id,
    creation_date,
    FORMAT_DATE('%Y-%m', DATE(creation_date)) AS month
  FROM `bigquery-public-data.stackoverflow.users`
  WHERE EXTRACT(YEAR FROM creation_date) = 2021
),

-- first question (if any) each 2021 user ever asked
first_questions AS (
  SELECT
    owner_user_id              AS user_id,
    MIN(creation_date)         AS first_question_date
  FROM `bigquery-public-data.stackoverflow.posts_questions`
  WHERE owner_user_id IS NOT NULL
  GROUP BY owner_user_id
),

-- answers posted within 30 days **after** the first question
answers_after_first_question AS (
  SELECT
    a.owner_user_id            AS user_id,
    MIN(a.creation_date)       AS first_answer_after_q
  FROM `bigquery-public-data.stackoverflow.posts_answers`  a
  JOIN first_questions         q
    ON q.user_id = a.owner_user_id
  WHERE a.creation_date >  q.first_question_date
    AND a.creation_date <= q.first_question_date + INTERVAL 30 DAY
  GROUP BY a.owner_user_id
),

-- combine user info with activity flags
user_activity AS (
  SELECT
    u.month,
    u.user_id,

    -- did the user ask at least one question within 30 days of sign-up?
    CASE
      WHEN q.first_question_date IS NOT NULL
           AND q.first_question_date <= u.creation_date + INTERVAL 30 DAY
      THEN 1 ELSE 0
    END                                           AS asked_within_30,

    -- did such a user answer within 30 days after their first question?
    CASE
      WHEN q.first_question_date IS NOT NULL
           AND q.first_question_date <= u.creation_date + INTERVAL 30 DAY
           AND ans.first_answer_after_q IS NOT NULL
      THEN 1 ELSE 0
    END                                           AS answered_after_q_within_30
  FROM users_2021                      u
  LEFT JOIN first_questions            q   ON q.user_id   = u.user_id
  LEFT JOIN answers_after_first_question ans ON ans.user_id = u.user_id
)

SELECT
  month,
  COUNT(*)                                                        AS total_new_users,
  ROUND(100 * SUM(asked_within_30) / COUNT(*),                4) AS pct_asked_within_30,
  ROUND(
        100 * SUM(CASE WHEN asked_within_30 = 1
                       THEN answered_after_q_within_30
                       ELSE 0 END)
/ NULLIF(SUM(asked_within_30),0) ,                              4) AS pct_answered_after_q_within_30
FROM user_activity
GROUP BY month
ORDER BY month;