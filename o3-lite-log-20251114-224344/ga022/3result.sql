/*  Weekly (Wk-1 / Wk-2 / Wk-3) retention for users whose very first
    “first_open” event occurred between 1-Sep-2018 and 7-Sep-2018
    (Asia/Shanghai).  A user is considered “retained” in a week if
    she fires at least one session_start during the corresponding
    7-day window after her cohort day.                                      */

WITH
/* -----------------------------------------------------------
   1.  Cohort : users whose FIRST first_open is in 1-7 Sep 2018
   ----------------------------------------------------------- */
cohort AS (
  SELECT
      user_pseudo_id,
      MIN(PARSE_DATE('%Y%m%d', event_date)) AS cohort_date          -- keep as DATE
  FROM `firebase-public-project.analytics_153293282.events_2018090*`   -- only 2018-09-01 … 2018-09-07 tables scanned
  WHERE _TABLE_SUFFIX BETWEEN '20180901' AND '20180907'
    AND event_name = 'first_open'
  GROUP BY user_pseudo_id
),

/* -----------------------------------------------------------
   2.  Subsequent session_start events of those users
       (covers days 1-21 after cohort window, i.e. up to 28-Sep)
   ----------------------------------------------------------- */
returns AS (
  SELECT
      e.user_pseudo_id,
      PARSE_DATE('%Y%m%d', e.event_date) AS event_day
  FROM `firebase-public-project.analytics_153293282.events_201809*` e
  JOIN cohort USING (user_pseudo_id)
  WHERE _TABLE_SUFFIX BETWEEN '20180902' AND '20180928'        -- only the days we really need
    AND e.event_name = 'session_start'                         -- clustered column, keeps scan light
),

/* -----------------------------------------------------------
   3.  Flag each user if she returned in week-1 / week-2 / week-3
   ----------------------------------------------------------- */
user_flags AS (
  SELECT
      c.user_pseudo_id,
      MAX(CASE WHEN DATE_DIFF(r.event_day, c.cohort_date, DAY) BETWEEN 1  AND  7  THEN 1 ELSE 0 END) AS wk1,
      MAX(CASE WHEN DATE_DIFF(r.event_day, c.cohort_date, DAY) BETWEEN 8  AND 14 THEN 1 ELSE 0 END) AS wk2,
      MAX(CASE WHEN DATE_DIFF(r.event_day, c.cohort_date, DAY) BETWEEN 15 AND 21 THEN 1 ELSE 0 END) AS wk3
  FROM cohort c
  LEFT JOIN returns r
         ON r.user_pseudo_id = c.user_pseudo_id
  GROUP BY c.user_pseudo_id
)

/* -----------------------------------------------------------
   4.  Final retention rates
   ----------------------------------------------------------- */
SELECT
    COUNT(*)                            AS cohort_size,
    ROUND(SUM(wk1) / COUNT(*), 4) AS week1_retention_rate,
    ROUND(SUM(wk2) / COUNT(*), 4) AS week2_retention_rate,
    ROUND(SUM(wk3) / COUNT(*), 4) AS week3_retention_rate
FROM user_flags;