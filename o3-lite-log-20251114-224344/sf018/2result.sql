/* -----------------------------------------------------------
   Push-notification engagement between 08:00 and 09:00 (UTC)
   on 01-Jun-2023
-------------------------------------------------------------*/
WITH
/*---------------------------------
  1.  STANDARDISE  EACH  EVENT TYPE
----------------------------------*/
send_events AS (
    SELECT
        "APP_GROUP_ID",
        "CAMPAIGN_ID",
        "USER_ID",
        "MESSAGE_VARIATION_ID"                       AS "MESSAGE_VARIATION_ID",
        "PLATFORM",
        "AD_TRACKING_ENABLED",
        NULL                                         AS "CARRIER",
        NULL                                         AS "BROWSER",
        NULL                                         AS "DEVICE_MODEL",
        "TIME"
    FROM BRAZE_USER_EVENT_DEMO_DATASET.PUBLIC."USERS_MESSAGES_PUSHNOTIFICATION_SEND_VIEW"

    UNION ALL

    SELECT
        "APP_GROUP_ID",
        "CAMPAIGN_ID",
        "USER_ID",
        "MESSAGE_VARIATION_API_ID"                   AS "MESSAGE_VARIATION_ID",
        "PLATFORM",
        "AD_TRACKING_ENABLED",
        NULL                                         AS "CARRIER",
        NULL                                         AS "BROWSER",
        NULL                                         AS "DEVICE_MODEL",
        "TIME"
    FROM BRAZE_USER_EVENT_DEMO_DATASET.PUBLIC."USERS_MESSAGES_PUSHNOTIFICATION_SEND_SHARED_VIEW"
),

bounce_events AS (
    SELECT
        "APP_GROUP_ID",
        "CAMPAIGN_ID",
        "USER_ID",
        "MESSAGE_VARIATION_ID",
        "PLATFORM",
        "AD_TRACKING_ENABLED",
        NULL                                         AS "CARRIER",
        NULL                                         AS "BROWSER",
        NULL                                         AS "DEVICE_MODEL",
        "TIME"
    FROM BRAZE_USER_EVENT_DEMO_DATASET.PUBLIC."USERS_MESSAGES_PUSHNOTIFICATION_BOUNCE_VIEW"

    UNION ALL

    SELECT
        NULL                                         AS "APP_GROUP_ID",
        NULL                                         AS "CAMPAIGN_ID",
        "USER_ID",
        "MESSAGE_VARIATION_API_ID"                   AS "MESSAGE_VARIATION_ID",
        "PLATFORM",
        NULL                                         AS "AD_TRACKING_ENABLED",
        NULL                                         AS "CARRIER",
        NULL                                         AS "BROWSER",
        NULL                                         AS "DEVICE_MODEL",
        "TIME"
    FROM BRAZE_USER_EVENT_DEMO_DATASET.PUBLIC."USERS_MESSAGES_PUSHNOTIFICATION_BOUNCE_SHARED_VIEW"
),

open_events AS (
    SELECT
        NULL                                         AS "APP_GROUP_ID",
        "CAMPAIGN_ID",
        "USER_ID",
        "MESSAGE_VARIATION_ID",
        "PLATFORM",
        "AD_TRACKING_ENABLED",
        "CARRIER",
        "BROWSER",
        "DEVICE_MODEL",
        "TIME"
    FROM BRAZE_USER_EVENT_DEMO_DATASET.PUBLIC."USERS_MESSAGES_PUSHNOTIFICATION_OPEN_VIEW"

    UNION ALL

    SELECT
        NULL                                         AS "APP_GROUP_ID",
        "CAMPAIGN_ID",
        "USER_ID",
        "MESSAGE_VARIATION_API_ID"                   AS "MESSAGE_VARIATION_ID",
        "PLATFORM",
        NULL                                         AS "AD_TRACKING_ENABLED",
        "CARRIER",
        "BROWSER",
        "DEVICE_MODEL",
        "TIME"
    FROM BRAZE_USER_EVENT_DEMO_DATASET.PUBLIC."USERS_MESSAGES_PUSHNOTIFICATION_OPEN_SHARED_VIEW"

    UNION ALL

    SELECT
        "APP_GROUP_ID",
        "CAMPAIGN_ID",
        "USER_ID",
        "MESSAGE_VARIATION_ID",
        "PLATFORM",
        "AD_TRACKING_ENABLED",
        "CARRIER",
        "BROWSER",
        "DEVICE_MODEL",
        "TIME"
    FROM BRAZE_USER_EVENT_DEMO_DATASET.PUBLIC."USERS_MESSAGES_PUSHNOTIFICATION_IOSFOREGROUND_VIEW"

    UNION ALL

    SELECT
        "APP_GROUP_ID",
        "CAMPAIGN_ID",
        "USER_ID",
        "MESSAGE_VARIATION_API_ID"                   AS "MESSAGE_VARIATION_ID",
        "PLATFORM",
        "AD_TRACKING_ENABLED",
        "CARRIER",
        "BROWSER",
        "DEVICE_MODEL",
        "TIME"
    FROM BRAZE_USER_EVENT_DEMO_DATASET.PUBLIC."USERS_MESSAGES_PUSHNOTIFICATION_IOSFOREGROUND_SHARED_VIEW"
),

influenced_open_events AS (
    SELECT
        NULL                                         AS "APP_GROUP_ID",
        "CAMPAIGN_ID",
        "USER_ID",
        "MESSAGE_VARIATION_ID",
        "PLATFORM",
        NULL                                         AS "AD_TRACKING_ENABLED",
        NULL                                         AS "CARRIER",
        NULL                                         AS "BROWSER",
        NULL                                         AS "DEVICE_MODEL",
        "TIME"
    FROM BRAZE_USER_EVENT_DEMO_DATASET.PUBLIC."USERS_MESSAGES_PUSHNOTIFICATION_INFLUENCEDOPEN_VIEW"

    UNION ALL

    SELECT
        NULL                                         AS "APP_GROUP_ID",
        "CAMPAIGN_ID",
        "USER_ID",
        "MESSAGE_VARIATION_API_ID"                   AS "MESSAGE_VARIATION_ID",
        "PLATFORM",
        NULL                                         AS "AD_TRACKING_ENABLED",
        NULL                                         AS "CARRIER",
        NULL                                         AS "BROWSER",
        NULL                                         AS "DEVICE_MODEL",
        "TIME"
    FROM BRAZE_USER_EVENT_DEMO_DATASET.PUBLIC."USERS_MESSAGES_PUSHNOTIFICATION_INFLUENCEDOPEN_SHARED_VIEW"
),

/*-------------------------------------------------
  2.  COMBINE  ALL  EVENTS & LIMIT  TO   1-HOUR  WINDOW
--------------------------------------------------*/
all_events AS (
    SELECT 'send'              AS "EVENT_TYPE", * 
    FROM   send_events 
    WHERE  "TIME" BETWEEN 1685606400 AND 1685610000      -- 2023-06-01 08:00-09:00 UTC

    UNION ALL
    SELECT 'bounce'            AS "EVENT_TYPE", *
    FROM   bounce_events
    WHERE  "TIME" BETWEEN 1685606400 AND 1685610000

    UNION ALL
    SELECT 'open'              AS "EVENT_TYPE", *
    FROM   open_events
    WHERE  "TIME" BETWEEN 1685606400 AND 1685610000

    UNION ALL
    SELECT 'influenced_open'   AS "EVENT_TYPE", *
    FROM   influenced_open_events
    WHERE  "TIME" BETWEEN 1685606400 AND 1685610000
)

/*------------------------------------------
  3.  FINAL  AGGREGATION  &  METRICS OUTPUT
-------------------------------------------*/
SELECT
    "APP_GROUP_ID",
    "CAMPAIGN_ID",
    "USER_ID",
    "MESSAGE_VARIATION_ID",
    "PLATFORM",
    "AD_TRACKING_ENABLED",
    "CARRIER",
    "BROWSER",
    "DEVICE_MODEL",

    /*  Total counts */
    SUM(CASE WHEN "EVENT_TYPE" = 'send'            THEN 1 ELSE 0 END)  AS push_notification_sends,
    SUM(CASE WHEN "EVENT_TYPE" = 'bounce'          THEN 1 ELSE 0 END)  AS push_notification_bounced,
    SUM(CASE WHEN "EVENT_TYPE" = 'open'            THEN 1 ELSE 0 END)  AS push_notification_open,
    SUM(CASE WHEN "EVENT_TYPE" = 'influenced_open' THEN 1 ELSE 0 END)  AS push_notification_influenced_open,

    /*  Unique-user flags (1 = user performed at least one such event within the hour)  */
    IFF(COUNT_IF("EVENT_TYPE" = 'send')            > 0, 1, 0)          AS unique_push_notification_sends,
    IFF(COUNT_IF("EVENT_TYPE" = 'bounce')          > 0, 1, 0)          AS unique_push_notification_bounced,
    IFF(COUNT_IF("EVENT_TYPE" = 'open')            > 0, 1, 0)          AS unique_push_notification_opened,
    IFF(COUNT_IF("EVENT_TYPE" = 'influenced_open') > 0, 1, 0)          AS unique_push_notification_influenced_open

FROM   all_events
GROUP  BY
    "APP_GROUP_ID",
    "CAMPAIGN_ID",
    "USER_ID",
    "MESSAGE_VARIATION_ID",
    "PLATFORM",
    "AD_TRACKING_ENABLED",
    "CARRIER",
    "BROWSER",
    "DEVICE_MODEL"
ORDER BY
    "APP_GROUP_ID",
    "CAMPAIGN_ID",
    "USER_ID",
    "MESSAGE_VARIATION_ID",
    "PLATFORM";