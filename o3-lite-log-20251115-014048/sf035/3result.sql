SELECT
    "APP_GROUP_ID",
    "EVENT_DATE"                                         AS "SESSION_START_DATE",
    COUNT(DISTINCT "USER_ID")                            AS "UNIQUE_USERS_STARTED_SESSION"
FROM (
      SELECT
          "APP_GROUP_ID",
          "USER_ID",
          /* derive event date from epoch TIME; if TIME is NULL use SF_CREATED_AT */
          COALESCE(
              TO_DATE(TO_TIMESTAMP("TIME")),             -- from epoch seconds
              CAST("SF_CREATED_AT" AS DATE)              -- fallback to timestamp column
          )                                              AS "EVENT_DATE"
      FROM BRAZE_USER_EVENT_DEMO_DATASET.PUBLIC."USERS_BEHAVIORS_APP_SESSIONSTART_VIEW"
)
WHERE "EVENT_DATE" BETWEEN '2023-06-01' AND '2023-06-07'
GROUP BY
    "APP_GROUP_ID",
    "EVENT_DATE"
ORDER BY
    "APP_GROUP_ID",
    "EVENT_DATE";