/* ---------------------------------------------------------------------------
   Push-notification engagement between 08:00 and 09:00 (UTC) on 2023-06-01
---------------------------------------------------------------------------*/

/* Unix–epoch boundaries for the one-hour window                        */
/* 2023-06-01 08:00:00 UTC = 1 685 606 400                              */
/* 2023-06-01 09:00:00 UTC = 1 685 610 000                              */

WITH
/* ---------------------------------
   1. SEND EVENTS  (pre-filtered)   */
send_events AS (
    SELECT
        "APP_GROUP_ID",
        "CAMPAIGN_ID",
        "USER_ID",
        "MESSAGE_VARIATION_ID",
        "PLATFORM",
        "AD_TRACKING_ENABLED",
        /* no carrier / browser / device info in send table */
        NULL::STRING  AS "CARRIER",
        NULL::STRING  AS "BROWSER",
        NULL::STRING  AS "DEVICE_MODEL",
        1 AS push_send,
        0 AS push_bounce,
        0 AS push_open,
        0 AS push_influenced
    FROM BRAZE_USER_EVENT_DEMO_DATASET.PUBLIC."USERS_MESSAGES_PUSHNOTIFICATION_SEND_VIEW"
    WHERE "TIME" >= 1685606400   -- 2023-06-01 08:00:00 UTC
      AND "TIME" <  1685610000   -- 2023-06-01 09:00:00 UTC
),

/* ---------------------------------
   2. BOUNCE EVENTS                 */
bounce_events AS (
    SELECT
        "APP_GROUP_ID",
        "CAMPAIGN_ID",
        "USER_ID",
        "MESSAGE_VARIATION_ID",
        "PLATFORM",
        "AD_TRACKING_ENABLED",
        NULL::STRING  AS "CARRIER",
        NULL::STRING  AS "BROWSER",
        NULL::STRING  AS "DEVICE_MODEL",
        0 AS push_send,
        1 AS push_bounce,
        0 AS push_open,
        0 AS push_influenced
    FROM BRAZE_USER_EVENT_DEMO_DATASET.PUBLIC."USERS_MESSAGES_PUSHNOTIFICATION_BOUNCE_VIEW"
    WHERE "TIME" >= 1685606400
      AND "TIME" <  1685610000
),

/* ---------------------------------
   3. OPEN EVENTS                   */
open_events AS (
    SELECT
        se."APP_GROUP_ID",
        o."CAMPAIGN_ID",
        o."USER_ID",
        o."MESSAGE_VARIATION_ID",
        o."PLATFORM",
        COALESCE(o."AD_TRACKING_ENABLED", se."AD_TRACKING_ENABLED") AS "AD_TRACKING_ENABLED",
        o."CARRIER",
        o."BROWSER",
        o."DEVICE_MODEL",
        0 AS push_send,
        0 AS push_bounce,
        1 AS push_open,
        0 AS push_influenced
    FROM BRAZE_USER_EVENT_DEMO_DATASET.PUBLIC."USERS_MESSAGES_PUSHNOTIFICATION_OPEN_VIEW" o
    JOIN send_events se
      ON  se."USER_ID" = o."USER_ID"
      AND se."CAMPAIGN_ID" = o."CAMPAIGN_ID"
      AND se."MESSAGE_VARIATION_ID" = o."MESSAGE_VARIATION_ID"
    WHERE o."TIME" >= 1685606400
      AND o."TIME" <  1685610000
),

/* ---------------------------------
   4. INFLUENCED OPEN EVENTS        */
influenced_open_events AS (
    SELECT
        se."APP_GROUP_ID",
        io."CAMPAIGN_ID",
        io."USER_ID",
        io."MESSAGE_VARIATION_ID",
        io."PLATFORM",
        se."AD_TRACKING_ENABLED"                                    AS "AD_TRACKING_ENABLED",
        io."CARRIER",
        io."BROWSER",
        io."DEVICE_MODEL",
        0 AS push_send,
        0 AS push_bounce,
        0 AS push_open,
        1 AS push_influenced
    FROM BRAZE_USER_EVENT_DEMO_DATASET.PUBLIC."USERS_MESSAGES_PUSHNOTIFICATION_INFLUENCEDOPEN_VIEW" io
    JOIN send_events se
      ON  se."USER_ID" = io."USER_ID"
      AND se."CAMPAIGN_ID" = io."CAMPAIGN_ID"
      AND se."MESSAGE_VARIATION_ID" = io."MESSAGE_VARIATION_ID"
    WHERE io."TIME" >= 1685606400
      AND io."TIME" <  1685610000
),

/* ---------------------------------
   5. UNION ALL                     */
all_events AS (
    SELECT * FROM send_events
    UNION ALL
    SELECT * FROM bounce_events
    UNION ALL
    SELECT * FROM open_events
    UNION ALL
    SELECT * FROM influenced_open_events
)

/* ---------------------------------
   6. FINAL AGGREGATION             */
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

    SUM(push_send)        AS "push_notification_sends",
    COUNT_IF(push_send  = 1)        AS "unique_push_notification_sends",

    SUM(push_bounce)      AS "push_notification_bounced",
    COUNT_IF(push_bounce = 1)       AS "unique_push_notification_bounced",

    SUM(push_open)        AS "push_notification_open",
    COUNT_IF(push_open   = 1)       AS "unique_push_notification_opened",

    SUM(push_influenced)  AS "push_notification_influenced_open",
    COUNT_IF(push_influenced = 1)   AS "unique_push_notification_influenced_open"
FROM  all_events
GROUP BY
    "APP_GROUP_ID",
    "CAMPAIGN_ID",
    "USER_ID",
    "MESSAGE_VARIATION_ID",
    "PLATFORM",
    "AD_TRACKING_ENABLED",
    "CARRIER",
    "BROWSER",
    "DEVICE_MODEL";