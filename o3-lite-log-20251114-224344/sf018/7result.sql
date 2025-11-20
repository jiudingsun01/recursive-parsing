/* ---------------------------------------------------------------------------
   Examine user engagement with push notifications that occurred
   between 08:00 and 09:00 (UTC) on 01-Jun-2023.
   Metrics returned per CAMPAIGN, MESSAGE_VARIATION and PLATFORM:
        • push_notification_sends / unique_push_notification_sends
        • push_notification_bounces / unique_push_notification_bounces
        • push_notification_opens  / unique_push_notification_opens
        • push_notification_influenced_opens /
          unique_push_notification_influenced_opens
---------------------------------------------------------------------------*/
WITH
/* ------------------------------------------------------------------ */
/* 1. Sends                                                           */
send_events AS (
    SELECT
        "CAMPAIGN_ID",
        "MESSAGE_VARIATION_ID",
        "PLATFORM",
        COUNT(*)                           AS push_notification_sends,
        COUNT(DISTINCT "USER_ID")          AS unique_push_notification_sends
    FROM BRAZE_USER_EVENT_DEMO_DATASET.PUBLIC.USERS_MESSAGES_PUSHNOTIFICATION_SEND_VIEW
    WHERE TO_TIMESTAMP_NTZ("TIME")
          BETWEEN '2023-06-01 08:00:00' AND '2023-06-01 09:00:00'
    GROUP BY
        "CAMPAIGN_ID",
        "MESSAGE_VARIATION_ID",
        "PLATFORM"
),
/* ------------------------------------------------------------------ */
/* 2. Bounces                                                         */
bounce_events AS (
    SELECT
        "CAMPAIGN_ID",
        "MESSAGE_VARIATION_ID",
        "PLATFORM",
        COUNT(*)                           AS push_notification_bounces,
        COUNT(DISTINCT "USER_ID")          AS unique_push_notification_bounces
    FROM BRAZE_USER_EVENT_DEMO_DATASET.PUBLIC.USERS_MESSAGES_PUSHNOTIFICATION_BOUNCE_VIEW
    WHERE TO_TIMESTAMP_NTZ("TIME")
          BETWEEN '2023-06-01 08:00:00' AND '2023-06-01 09:00:00'
    GROUP BY
        "CAMPAIGN_ID",
        "MESSAGE_VARIATION_ID",
        "PLATFORM"
),
/* ------------------------------------------------------------------ */
/* 3. Opens                                                           */
open_events AS (
    SELECT
        "CAMPAIGN_ID",
        "MESSAGE_VARIATION_ID",
        "PLATFORM",
        COUNT(*)                           AS push_notification_opens,
        COUNT(DISTINCT "USER_ID")          AS unique_push_notification_opens
    FROM BRAZE_USER_EVENT_DEMO_DATASET.PUBLIC.USERS_MESSAGES_PUSHNOTIFICATION_OPEN_VIEW
    WHERE TO_TIMESTAMP_NTZ("TIME")
          BETWEEN '2023-06-01 08:00:00' AND '2023-06-01 09:00:00'
    GROUP BY
        "CAMPAIGN_ID",
        "MESSAGE_VARIATION_ID",
        "PLATFORM"
),
/* ------------------------------------------------------------------ */
/* 4. Influenced Opens                                                */
influenced_open_events AS (
    SELECT
        "CAMPAIGN_ID",
        "MESSAGE_VARIATION_ID",
        "PLATFORM",
        COUNT(*)                           AS push_notification_influenced_opens,
        COUNT(DISTINCT "USER_ID")          AS unique_push_notification_influenced_opens
    FROM BRAZE_USER_EVENT_DEMO_DATASET.PUBLIC.USERS_MESSAGES_PUSHNOTIFICATION_INFLUENCEDOPEN_VIEW
    WHERE TO_TIMESTAMP_NTZ("TIME")
          BETWEEN '2023-06-01 08:00:00' AND '2023-06-01 09:00:00'
    GROUP BY
        "CAMPAIGN_ID",
        "MESSAGE_VARIATION_ID",
        "PLATFORM"
)
/* ------------------------------------------------------------------ */
/* 5. Combine all metrics                                             */
SELECT
    COALESCE(s."CAMPAIGN_ID",  b."CAMPAIGN_ID",  o."CAMPAIGN_ID",  i."CAMPAIGN_ID")      AS "CAMPAIGN_ID",
    COALESCE(s."MESSAGE_VARIATION_ID", b."MESSAGE_VARIATION_ID",
             o."MESSAGE_VARIATION_ID", i."MESSAGE_VARIATION_ID")                          AS "MESSAGE_VARIATION_ID",
    COALESCE(s."PLATFORM", b."PLATFORM", o."PLATFORM", i."PLATFORM")                      AS "PLATFORM",

    /* Sends */
    COALESCE(s.push_notification_sends, 0)                         AS push_notification_sends,
    COALESCE(s.unique_push_notification_sends, 0)                  AS unique_push_notification_sends,

    /* Bounces */
    COALESCE(b.push_notification_bounces, 0)                       AS push_notification_bounces,
    COALESCE(b.unique_push_notification_bounces, 0)                AS unique_push_notification_bounces,

    /* Opens */
    COALESCE(o.push_notification_opens, 0)                         AS push_notification_opens,
    COALESCE(o.unique_push_notification_opens, 0)                  AS unique_push_notification_opens,

    /* Influenced Opens */
    COALESCE(i.push_notification_influenced_opens, 0)              AS push_notification_influenced_opens,
    COALESCE(i.unique_push_notification_influenced_opens, 0)       AS unique_push_notification_influenced_opens

FROM send_events              s
FULL OUTER JOIN bounce_events b
       ON  s."CAMPAIGN_ID"          = b."CAMPAIGN_ID"
       AND s."MESSAGE_VARIATION_ID" = b."MESSAGE_VARIATION_ID"
       AND s."PLATFORM"             = b."PLATFORM"
FULL OUTER JOIN open_events   o
       ON  COALESCE(s."CAMPAIGN_ID", b."CAMPAIGN_ID")          = o."CAMPAIGN_ID"
       AND COALESCE(s."MESSAGE_VARIATION_ID", b."MESSAGE_VARIATION_ID") = o."MESSAGE_VARIATION_ID"
       AND COALESCE(s."PLATFORM", b."PLATFORM")                = o."PLATFORM"
FULL OUTER JOIN influenced_open_events i
       ON  COALESCE(s."CAMPAIGN_ID", b."CAMPAIGN_ID", o."CAMPAIGN_ID")          = i."CAMPAIGN_ID"
       AND COALESCE(s."MESSAGE_VARIATION_ID", b."MESSAGE_VARIATION_ID",
                    o."MESSAGE_VARIATION_ID")                                   = i."MESSAGE_VARIATION_ID"
       AND COALESCE(s."PLATFORM", b."PLATFORM", o."PLATFORM")                   = i."PLATFORM"
ORDER BY
    "CAMPAIGN_ID",
    "MESSAGE_VARIATION_ID",
    "PLATFORM";