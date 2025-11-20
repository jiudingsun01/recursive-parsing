WITH new_users_2021 AS (
  SELECT
    id        AS user_id,
    creation_date
  FROM `bigquery-public-data.stackoverflow.users`
  WHERE EXTRACT(YEAR FROM creation_date) = 2021
),

/* users who asked ≥1 question within 30 days of signing-up */
user_questions AS (
  SELECT
    u.user_id,
    MIN(q.creation_date) AS first_question_date           -- first question within the 30-day window
  FROM new_users_2021 u
  JOIN `bigquery-public-data.stackoverflow.posts_questions` q
        ON q.owner_user_id = u.user_id
       AND q.owner_user_id IS NOT NULL
       AND q.creation_date BETWEEN u.creation_date
                               AND TIMESTAMP_ADD(u.creation_date, INTERVAL 30 DAY)
  GROUP BY u.user_id
),

/* of the above, users who answered ≥1 question AFTER their first question
   and within 30 days following that first question */
user_answers AS (
  SELECT DISTINCT
    uq.user_id
  FROM user_questions  uq
  JOIN `bigquery-public-data.stackoverflow.posts_answers` a
        ON a.owner_user_id = uq.user_id
       AND a.owner_user_id IS NOT NULL
       AND a.creation_date  >  uq.first_question_date
       AND a.creation_date <= TIMESTAMP_ADD(uq.first_question_date, INTERVAL 30 DAY)
)

SELECT
  EXTRACT(MONTH FROM u.creation_date)                    AS month,
  COUNT(*)                                               AS new_users,
  ROUND(100 * COUNTIF(q.user_id IS NOT NULL)
/          NULLIF(COUNT(*),0), 4)                        AS pct_with_question,
  ROUND(100 * COUNTIF(a.user_id IS NOT NULL)
/          NULLIF(COUNTIF(q.user_id IS NOT NULL),0), 4) AS pct_with_answer_after_question
FROM new_users_2021               u
LEFT JOIN user_questions q ON u.user_id = q.user_id
LEFT JOIN user_answers   a ON u.user_id = a.user_id
GROUP BY month
ORDER BY month;