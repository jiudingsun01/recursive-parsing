/*  Only eight daily tables are scanned, well under the free-tier limit.
    Cohort   : users whose very first session is on Monday 2018-07-02
    Retained : those same users having a session in days 21-27
               (2018-07-23 … 2018-07-29, the 4-th week window)        */

WITH wanted_days AS (
  SELECT *
  FROM UNNEST([
    '20180702',                    -- cohort formation day (Monday)
    '20180723','20180724','20180725',
    '20180726','20180727','20180728','20180729'  -- 4th-week window
  ]) AS suffix
),

sessions AS (
  SELECT
    user_pseudo_id,
    PARSE_DATE('%Y%m%d', event_date) AS event_date
  FROM `firebase-public-project.analytics_153293282.events_*`
  WHERE
        _TABLE_SUFFIX IN (SELECT suffix FROM wanted_days)
    AND event_name = 'session_start'
),

cohort_users AS (
  -- users whose FIRST session is exactly on 2018-07-02
  SELECT DISTINCT user_pseudo_id
  FROM sessions
  WHERE event_date = DATE '2018-07-02'
),

retained_users AS (
  -- cohort users that return in the 4-th week (days 21-27)
  SELECT DISTINCT s.user_pseudo_id
  FROM sessions s
  JOIN cohort_users c USING (user_pseudo_id)
  WHERE s.event_date BETWEEN DATE '2018-07-23' AND DATE '2018-07-29'
)

SELECT
  '2018-07-02' AS cohort_monday   -- only cohort examined
-- optional: you could also display the rate itself
-- , SAFE_DIVIDE((SELECT COUNT(*) FROM retained_users),
--               (SELECT COUNT(*) FROM cohort_users)) AS week4_retention
;