/*  Examine user engagement with push notifications
    for the one–hour window 08:00–09:00 (UTC) on 01-Jun-2023          */

WITH
/* ---------------------------------------------------- */
/* 1.  Push-notification SEND events                    */
send_events AS (
    SELECT
        "APP_GROUP_ID",
        "CAMPAIGN_ID",
        "USER_ID",
        "MESSAGE_VARIATION_ID",
        "PLATFORM",
        "AD_TRACKING_ENABLED",
        NULL::TEXT  AS "DEVICE_MODEL",
        NULL::TEXT  AS "CARRIER",
        NULL::TEXT  AS "BROWSER",
        1           AS "is_send",
        0           AS "is_bounce",
        0           AS "is_open",
        0           AS "is_influenced"
    FROM BRAZE_USER_EVENT_DEMO_DATASET.PUBLIC."USERS_MESSAGES_PUSHNOTIFICATION_SEND_VIEW"
    WHERE "TIME"
          BETWEEN DATE_PART(EPOCH_SECOND, TO_TIMESTAMP_NTZ('2023-06-01 08:00:00'))
              AND DATE_PART(EPOCH_SECOND, TO_TIMESTAMP_NTZ('2023-06-01 09:00:00'))
),

/* ---------------------------------------------------- */
/* 2.  Push-notification BOUNCE events                  */
bounce_events AS (
    SELECT
        "APP_GROUP_ID",
        "CAMPAIGN_ID",
        "USER_ID",
        "MESSAGE_VARIATION_ID",
        "PLATFORM",
        "AD_TRACKING_ENABLED",
        NULL::TEXT  AS "DEVICE_MODEL",
        NULL::TEXT  AS "CARRIER",
        NULL::TEXT  AS "BROWSER",
        0           AS "is_send",
        1           AS "is_bounce",
        0           AS "is_open",
        0           AS "is_influenced"
    FROM BRAZE_USER_EVENT_DEMO_DATASET.PUBLIC."USERS_MESSAGES_PUSHNOTIFICATION_BOUNCE_VIEW"
    WHERE "TIME"
          BETWEEN DATE_PART(EPOCH_SECOND, TO_TIMESTAMP_NTZ('2023-06-01 08:00:00'))
              AND DATE_PART(EPOCH_SECOND, TO_TIMESTAMP_NTZ('2023-06-01 09:00:00'))
),

/* ---------------------------------------------------- */
/* 3.  Push-notification OPEN events                    */
open_events AS (
    SELECT
        NULL       AS "APP_GROUP_ID",
        "CAMPAIGN_ID",
        "USER_ID",
        "MESSAGE_VARIATION_ID",
        "PLATFORM",
        "AD_TRACKING_ENABLED",
        "DEVICE_MODEL",
        "CARRIER",
        "BROWSER",
        0           AS "is_send",
        0           AS "is_bounce",
        1           AS "is_open",
        0           AS "is_influenced"
    FROM BRAZE_USER_EVENT_DEMO_DATASET.PUBLIC."USERS_MESSAGES_PUSHNOTIFICATION_OPEN_VIEW"
    WHERE "TIME"
          BETWEEN DATE_PART(EPOCH_SECOND, TO_TIMESTAMP_NTZ('2023-06-01 08:00:00'))
              AND DATE_PART(EPOCH_SECOND, TO_TIMESTAMP_NTZ('2023-06-01 09:00:00'))
),

/* ---------------------------------------------------- */
/* 4.  Push-notification INFLUENCED-OPEN events         */
influenced_events AS (
    SELECT
        NULL       AS "APP_GROUP_ID",
        "CAMPAIGN_ID",
        "USER_ID",
        "MESSAGE_VARIATION_ID",
        "PLATFORM",
        NULL        AS "AD_TRACKING_ENABLED",
        "DEVICE_MODEL",
        "CARRIER",
        "BROWSER",
        0           AS "is_send",
        0           AS "is_bounce",
        0           AS "is_open",
        1           AS "is_influenced"
    FROM BRAZE_USER_EVENT_DEMO_DATASET.PUBLIC."USERS_MESSAGES_PUSHNOTIFICATION_INFLUENCEDOPEN_VIEW"
    WHERE "TIME"
          BETWEEN DATE_PART(EPOCH_SECOND, TO_TIMESTAMP_NTZ('2023-06-01 08:00:00'))
              AND DATE_PART(EPOCH_SECOND, TO_TIMESTAMP_NTZ('2023-06-01 09:00:00'))
),

/* ---------------------------------------------------- */
/* 5.  Combine all event types                          */
all_events AS (
    SELECT * FROM send_events
    UNION ALL
    SELECT * FROM bounce_events
    UNION ALL
    SELECT * FROM open_events
    UNION ALL
    SELECT * FROM influenced_events
)

/* ---------------------------------------------------- */
/* 6.  Aggregate metrics                                */
SELECT
    "APP_GROUP_ID",
    "CAMPAIGN_ID",
    "MESSAGE_VARIATION_ID",
    "PLATFORM",
    "AD_TRACKING_ENABLED",
    "DEVICE_MODEL",
    "CARRIER",
    "BROWSER",

    /*  overall counts                                   */
    SUM("is_send")        AS "push_notification_sends",
    COUNT(DISTINCT CASE WHEN "is_send"       = 1 THEN "USER_ID" END)
                          AS "unique_push_notification_sends",

    SUM("is_bounce")      AS "push_notification_bounced",
    COUNT(DISTINCT CASE WHEN "is_bounce"     = 1 THEN "USER_ID" END)
                          AS "unique_push_notification_bounced",

    SUM("is_open")        AS "push_notification_open",
    COUNT(DISTINCT CASE WHEN "is_open"       = 1 THEN "USER_ID" END)
                          AS "unique_push_notification_opened",

    SUM("is_influenced")  AS "push_notification_influenced_open",
    COUNT(DISTINCT CASE WHEN "is_influenced" = 1 THEN "USER_ID" END)
                          AS "unique_push_notification_influenced_open"

FROM all_events
GROUP BY
    "APP_GROUP_ID",
    "CAMPAIGN_ID",
    "MESSAGE_VARIATION_ID",
    "PLATFORM",
    "AD_TRACKING_ENABLED",
    "DEVICE_MODEL",
    "CARRIER",
    "BROWSER"
ORDER BY
    "APP_GROUP_ID",
    "CAMPAIGN_ID",
    "MESSAGE_VARIATION_ID",
    "PLATFORM";