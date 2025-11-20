WITH first_visits AS (
  SELECT
    session,
    path,
    MIN(stamp) AS first_stamp          -- earliest time that session saw each path
  FROM form_log
  WHERE path IN ('/regist/input', '/regist/confirm')
  GROUP BY session, path
)
SELECT COUNT(*) AS cnt_sessions
FROM (
  SELECT f1.session
  FROM first_visits AS f1
  JOIN first_visits AS f2
    ON f1.session = f2.session
   AND f1.path    = '/regist/input'
   AND f2.path    = '/regist/confirm'
   AND f1.first_stamp < f2.first_stamp   -- input came before confirm
  GROUP BY f1.session                    -- ensure uniqueness
) AS ordered_sessions;