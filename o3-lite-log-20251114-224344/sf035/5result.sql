WITH session_data AS (
    SELECT
        "APP_GROUP_ID",
        /* Determine the calendar day of the session start */
        CASE 
            WHEN "TIME" IS NOT NULL 
                 THEN DATE_TRUNC('DAY', TO_TIMESTAMP_LTZ("TIME"))
            ELSE DATE_TRUNC('DAY', "SF_CREATED_AT")
        END                                           AS session_day,
        "USER_ID"
    FROM BRAZE_USER_EVENT_DEMO_DATASET.PUBLIC."USERS_BEHAVIORS_APP_SESSIONSTART_VIEW"
)

SELECT
    "APP_GROUP_ID",
    session_day                                    AS "SESSION_START_DAY",
    COUNT(DISTINCT "USER_ID")                      AS "UNIQUE_USERS_STARTED_SESSION"
FROM session_data
/* Restrict to the requested 7-day window */
WHERE session_day BETWEEN '2023-06-01'::date AND '2023-06-07'::date
GROUP BY
    "APP_GROUP_ID",
    session_day
ORDER BY
    session_day,
    "APP_GROUP_ID";