/* ----------------------------------------------------------------------
   Push-Notification Engagement (08:00–09:00 UTC, 01-Jun-2023)
   ----------------------------------------------------------------------
   • Counts sends, bounces, opens and influenced-opens
   • Provides both total events and unique-user counts
   • Grouped by campaign / message / platform / device attributes
------------------------------------------------------------------------ */

WITH one_hour_window AS (
    /* 01-Jun-2023 08:00:00 – 08:59:59 UTC                           */
    SELECT 
        1685606400 :: NUMBER AS start_ts ,   -- 2023-06-01 08:00:00 UTC
        1685610000 :: NUMBER AS end_ts       -- 2023-06-01 09:00:00 UTC
),

/* ------------------------------------------------------------------ */
/* 1) SEND EVENTS                                                     */
/* ------------------------------------------------------------------ */
send_events AS (
    SELECT
        s."APP_GROUP_ID",
        s."CAMPAIGN_ID",
        s."USER_ID",
        s."MESSAGE_VARIATION_ID",
        s."PLATFORM",
        s."AD_TRACKING_ENABLED",
        NULL      AS "DEVICE_MODEL",
        NULL      AS "CARRIER",
        NULL      AS "BROWSER",
        1         AS "push_notification_sends",
        0         AS "push_notification_bounced",
        0         AS "push_notification_open",
        0         AS "push_notification_influenced_open"
    FROM BRAZE_USER_EVENT_DEMO_DATASET.PUBLIC."USERS_MESSAGES_PUSHNOTIFICATION_SEND_VIEW" s
    JOIN one_hour_window w
      ON s."TIME" >= w.start_ts
     AND s."TIME" <  w.end_ts
),

/* ------------------------------------------------------------------ */
/* 2) BOUNCE EVENTS                                                   */
/* ------------------------------------------------------------------ */
bounce_events AS (
    SELECT
        b."APP_GROUP_ID",
        b."CAMPAIGN_ID",
        b."USER_ID",
        b."MESSAGE_VARIATION_ID",
        b."PLATFORM",
        b."AD_TRACKING_ENABLED",
        NULL      AS "DEVICE_MODEL",
        NULL      AS "CARRIER",
        NULL      AS "BROWSER",
        0         AS "push_notification_sends",
        1         AS "push_notification_bounced",
        0         AS "push_notification_open",
        0         AS "push_notification_influenced_open"
    FROM BRAZE_USER_EVENT_DEMO_DATASET.PUBLIC."USERS_MESSAGES_PUSHNOTIFICATION_BOUNCE_VIEW" b
    JOIN one_hour_window w
      ON b."TIME" >= w.start_ts
     AND b."TIME" <  w.end_ts
),

/* ------------------------------------------------------------------ */
/* 3) OPEN EVENTS                                                     */
/* ------------------------------------------------------------------ */
open_events AS (
    SELECT
        NULL      AS "APP_GROUP_ID",
        o."CAMPAIGN_ID",
        o."USER_ID",
        o."MESSAGE_VARIATION_ID",
        o."PLATFORM",
        o."AD_TRACKING_ENABLED",
        o."DEVICE_MODEL",
        o."CARRIER",
        o."BROWSER",
        0         AS "push_notification_sends",
        0         AS "push_notification_bounced",
        1         AS "push_notification_open",
        0         AS "push_notification_influenced_open"
    FROM BRAZE_USER_EVENT_DEMO_DATASET.PUBLIC."USERS_MESSAGES_PUSHNOTIFICATION_OPEN_VIEW" o
    JOIN one_hour_window w
      ON o."TIME" >= w.start_ts
     AND o."TIME" <  w.end_ts
),

/* ------------------------------------------------------------------ */
/* 4) INFLUENCED OPEN EVENTS                                          */
/* ------------------------------------------------------------------ */
influenced_open_events AS (
    SELECT
        NULL      AS "APP_GROUP_ID",
        io."CAMPAIGN_ID",
        io."USER_ID",
        io."MESSAGE_VARIATION_ID",
        io."PLATFORM",
        NULL      :: BOOLEAN AS "AD_TRACKING_ENABLED",
        io."DEVICE_MODEL",
        io."CARRIER",
        io."BROWSER",
        0         AS "push_notification_sends",
        0         AS "push_notification_bounced",
        0         AS "push_notification_open",
        1         AS "push_notification_influenced_open"
    FROM BRAZE_USER_EVENT_DEMO_DATASET.PUBLIC."USERS_MESSAGES_PUSHNOTIFICATION_INFLUENCEDOPEN_VIEW" io
    JOIN one_hour_window w
      ON io."TIME" >= w.start_ts
     AND io."TIME" <  w.end_ts
),

/* ------------------------------------------------------------------ */
/* UNION ALL EVENT STREAMS                                            */
/* ------------------------------------------------------------------ */
all_events AS (
    SELECT * FROM send_events
    UNION ALL
    SELECT * FROM bounce_events
    UNION ALL
    SELECT * FROM open_events
    UNION ALL
    SELECT * FROM influenced_open_events
)

/* ------------------------------------------------------------------ */
/* FINAL AGGREGATION                                                  */
/* ------------------------------------------------------------------ */
SELECT
    "APP_GROUP_ID",
    "CAMPAIGN_ID",
    "MESSAGE_VARIATION_ID",
    "PLATFORM",
    "AD_TRACKING_ENABLED",
    "DEVICE_MODEL",
    "CARRIER",
    "BROWSER",
    /* Totals */
    SUM("push_notification_sends")                 AS "push_notification_sends",
    SUM("push_notification_bounced")               AS "push_notification_bounced",
    SUM("push_notification_open")                  AS "push_notification_open",
    SUM("push_notification_influenced_open")       AS "push_notification_influenced_open",
    /* Unique-user counts */
    COUNT(DISTINCT CASE WHEN "push_notification_sends"             = 1 THEN "USER_ID" END) AS "unique_push_notification_sends",
    COUNT(DISTINCT CASE WHEN "push_notification_bounced"           = 1 THEN "USER_ID" END) AS "unique_push_notification_bounced",
    COUNT(DISTINCT CASE WHEN "push_notification_open"              = 1 THEN "USER_ID" END) AS "unique_push_notification_opened",
    COUNT(DISTINCT CASE WHEN "push_notification_influenced_open"   = 1 THEN "USER_ID" END) AS "unique_push_notification_influenced_open"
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
    "CAMPAIGN_ID",
    "MESSAGE_VARIATION_ID",
    "PLATFORM";