-- Monthly statistics for users created in 2021
WITH new_users AS (
  SELECT
    id                            AS user_id,
    creation_date,
    FORMAT_DATE('%Y-%m', DATE(creation_date)) AS month             -- e.g. 2021-03
  FROM `bigquery-public-data.stackoverflow.users`
  WHERE DATE(creation_date) BETWEEN '2021-01-01' AND '2021-12-31'
),

-- first question (if any) asked within 30 days of sign-up
user_questions AS (
  SELECT
    nu.user_id,
    MIN(pq.creation_date) AS first_question_ts
  FROM new_users AS nu
  JOIN `bigquery-public-data.stackoverflow.posts_questions` AS pq
        ON pq.owner_user_id = nu.user_id
       AND pq.creation_date BETWEEN nu.creation_date
                                AND TIMESTAMP_ADD(nu.creation_date, INTERVAL 30 DAY)
  GROUP BY nu.user_id
),

-- answers given after that first question and within 30 days of it
user_answers AS (
  SELECT DISTINCT uq.user_id
  FROM user_questions AS uq
  JOIN `bigquery-public-data.stackoverflow.posts_answers` AS pa
        ON pa.owner_user_id = uq.user_id
       AND pa.creation_date >  uq.first_question_ts
       AND pa.creation_date <= TIMESTAMP_ADD(uq.first_question_ts, INTERVAL 30 DAY)
)

SELECT
  nu.month,
  COUNT(*)                                              AS total_new_users,
  COUNTIF(uq.user_id IS NOT NULL)                       AS new_users_with_question_30d,
  ROUND(SAFE_DIVIDE(COUNTIF(uq.user_id IS NOT NULL),
                    COUNT(*)) * 100, 4)                 AS pct_with_question_30d,
  COUNTIF(ua.user_id IS NOT NULL)                       AS askers_with_answer_30d,
  ROUND(SAFE_DIVIDE(COUNTIF(ua.user_id IS NOT NULL),
                    NULLIF(COUNTIF(uq.user_id IS NOT NULL),0)) * 100, 4)
                                                        AS pct_askers_with_answer_30d
FROM new_users AS nu
LEFT JOIN user_questions AS uq
       ON nu.user_id = uq.user_id
LEFT JOIN user_answers  AS ua
       ON nu.user_id = ua.user_id
GROUP BY nu.month
ORDER BY nu.month;