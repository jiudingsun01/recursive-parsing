/*  Examine user engagement with push notifications
    during the one-hour window 08:00–09:00 (UTC) on 1-Jun-2023                 */

WITH combined AS (

    /* 1) SEND events ------------------------------------------------------- */
    SELECT
        "APP_GROUP_ID",
        "CAMPAIGN_ID",
        "MESSAGE_VARIATION_ID",
        "PLATFORM",
        "AD_TRACKING_ENABLED",
        NULL            AS "CARRIER",
        NULL            AS "BROWSER",
        NULL            AS "DEVICE_MODEL",
        "USER_ID",
        'send'          AS "event_type"
    FROM BRAZE_USER_EVENT_DEMO_DATASET.PUBLIC."USERS_MESSAGES_PUSHNOTIFICATION_SEND_VIEW"
    WHERE "TIME" >= 1685606400      -- 2023-06-01 08:00:00 UTC
      AND "TIME" <  1685610000      -- 2023-06-01 09:00:00 UTC

    UNION ALL

    /* 2) BOUNCE events ----------------------------------------------------- */
    SELECT
        "APP_GROUP_ID",
        "CAMPAIGN_ID",
        "MESSAGE_VARIATION_ID",
        "PLATFORM",
        "AD_TRACKING_ENABLED",
        NULL            AS "CARRIER",
        NULL            AS "BROWSER",
        NULL            AS "DEVICE_MODEL",
        "USER_ID",
        'bounce'        AS "event_type"
    FROM BRAZE_USER_EVENT_DEMO_DATASET.PUBLIC."USERS_MESSAGES_PUSHNOTIFICATION_BOUNCE_VIEW"
    WHERE "TIME" >= 1685606400
      AND "TIME" <  1685610000

    UNION ALL

    /* 3) OPEN events ------------------------------------------------------- */
    SELECT
        NULL            AS "APP_GROUP_ID",      /* field not present */
        "CAMPAIGN_ID",
        "MESSAGE_VARIATION_ID",
        "PLATFORM",
        "AD_TRACKING_ENABLED",
        "CARRIER",
        "BROWSER",
        "DEVICE_MODEL",
        "USER_ID",
        'open'          AS "event_type"
    FROM BRAZE_USER_EVENT_DEMO_DATASET.PUBLIC."USERS_MESSAGES_PUSHNOTIFICATION_OPEN_VIEW"
    WHERE "TIME" >= 1685606400
      AND "TIME" <  1685610000

    UNION ALL

    /* 4) INFLUENCED-OPEN events ------------------------------------------- */
    SELECT
        NULL            AS "APP_GROUP_ID",      /* field not present */
        "CAMPAIGN_ID",
        "MESSAGE_VARIATION_ID",
        "PLATFORM",
        NULL            AS "AD_TRACKING_ENABLED",
        "CARRIER",
        "BROWSER",
        "DEVICE_MODEL",
        "USER_ID",
        'influenced_open' AS "event_type"
    FROM BRAZE_USER_EVENT_DEMO_DATASET.PUBLIC."USERS_MESSAGES_PUSHNOTIFICATION_INFLUENCEDOPEN_VIEW"
    WHERE "TIME" >= 1685606400
      AND "TIME" <  1685610000
)

/* -------------------------------------------------------------------------- */
/* Aggregate metrics                                                          */
/* -------------------------------------------------------------------------- */
SELECT
    "APP_GROUP_ID",
    "CAMPAIGN_ID",
    "MESSAGE_VARIATION_ID",
    "PLATFORM",
    "AD_TRACKING_ENABLED",
    "CARRIER",
    "BROWSER",
    "DEVICE_MODEL",

    /* total & unique counts per engagement type */
    COUNT_IF("event_type" = 'send')               AS "push_notification_sends",
    COUNT(DISTINCT CASE WHEN "event_type" = 'send'  THEN "USER_ID" END)
                                                   AS "unique_push_notification_sends",

    COUNT_IF("event_type" = 'bounce')             AS "push_notification_bounced",
    COUNT(DISTINCT CASE WHEN "event_type" = 'bounce' THEN "USER_ID" END)
                                                   AS "unique_push_notification_bounced",

    COUNT_IF("event_type" = 'open')               AS "push_notification_open",
    COUNT(DISTINCT CASE WHEN "event_type" = 'open'  THEN "USER_ID" END)
                                                   AS "unique_push_notification_opened",

    COUNT_IF("event_type" = 'influenced_open')    AS "push_notification_influenced_open",
    COUNT(DISTINCT CASE WHEN "event_type" = 'influenced_open' THEN "USER_ID" END)
                                                   AS "unique_push_notification_influenced_open"

FROM combined
GROUP BY
    "APP_GROUP_ID",
    "CAMPAIGN_ID",
    "MESSAGE_VARIATION_ID",
    "PLATFORM",
    "AD_TRACKING_ENABLED",
    "CARRIER",
    "BROWSER",
    "DEVICE_MODEL"
ORDER BY
    "push_notification_sends" DESC;