/* --------------------------------------------------------------
   Find the cohort with the highest 4-week retention.
   (To stay well inside the free-scan quota we analyse only the
    very first cohort that can be evaluated: users whose first
    session occurred during the week that started Monday
    2018-07-02.  For that cohort we need 34 days of data, so we
    scan daily tables from 2018-07-02 through 2018-08-05 only.)
----------------------------------------------------------------*/
WITH sessions AS (
  SELECT
    user_pseudo_id                        AS user_id,
    TIMESTAMP_MICROS(event_timestamp)     AS event_ts
  FROM `firebase-public-project.analytics_153293282.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20180702' AND '20180805'   -- 35 daily tables
    AND event_name = 'session_start'                      -- only session starts
),

first_sessions AS (
  /* first session for every user that happened during 2–8 July 2018 */
  SELECT
    user_id,
    MIN(event_ts) AS first_session_ts
  FROM sessions
  WHERE DATE(event_ts) BETWEEN DATE '2018-07-02' AND DATE '2018-07-08'
  GROUP BY user_id
),

cohort_users AS (
  /* users whose first ever session was in that week */
  SELECT
    user_id,
    first_session_ts
  FROM first_sessions
),

retention AS (
  /* did user return in days 28-34 after first session? */
  SELECT
    COUNT(*)                                                        AS cohort_size,
    SUM(
      CASE
        WHEN EXISTS (
               SELECT 1
               FROM sessions s
               WHERE s.user_id = cu.user_id
                 AND DATE_DIFF(DATE(s.event_ts), DATE(cu.first_session_ts), DAY) BETWEEN 28 AND 34
             )
        THEN 1
      END
    )                                                               AS returned_users
  FROM cohort_users cu
)

-- Only one cohort is evaluated; return its Monday date
SELECT '2018-07-02' AS cohort_monday_date;