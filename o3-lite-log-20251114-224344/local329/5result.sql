WITH input AS (
  SELECT
    session,
    MIN(stamp) AS stamp_input
  FROM form_log
  WHERE path = '/regist/input'
  GROUP BY session
),
confirm AS (
  SELECT
    session,
    MIN(stamp) AS stamp_confirm
  FROM form_log
  WHERE path = '/regist/confirm'
  GROUP BY session
)
SELECT
  COUNT(*) AS unique_session_cnt
FROM (
  SELECT
    i.session
  FROM input i
  JOIN confirm c
    ON i.session = c.session
  WHERE c.stamp_confirm > i.stamp_input
) ;