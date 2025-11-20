/* ---------------------------------------------------------------------------
   Push-notification engagement between 08:00 and 09:00 (UTC) on 01-Jun-2023
----------------------------------------------------------------------------*/
WITH
/*---------------------------------------------------------------------------
  1) Time window boundaries (UNIX seconds)
---------------------------------------------------------------------------*/
params AS (
    SELECT
        DATE_PART(EPOCH_SECOND, TO_TIMESTAMP('2023-06-01 08:00:00')) AS window_start ,
        DATE_PART(EPOCH_SECOND, TO_TIMESTAMP('2023-06-01 09:00:00')) AS window_end
),

/*---------------------------------------------------------------------------
  2) Sends
---------------------------------------------------------------------------*/
send_events AS (
    SELECT
        "APP_GROUP_ID",
        "CAMPAIGN_ID",
        "MESSAGE_VARIATION_ID",
        "PLATFORM",
        COUNT(*)                              AS push_notification_sends,
        COUNT(DISTINCT "USER_ID")             AS unique_push_notification_sends
    FROM "BRAZE_USER_EVENT_DEMO_DATASET"."PUBLIC"."USERS_MESSAGES_PUSHNOTIFICATION_SEND_VIEW", params
    WHERE "TIME" BETWEEN params.window_start AND params.window_end - 1
    GROUP BY
        "APP_GROUP_ID",
        "CAMPAIGN_ID",
        "MESSAGE_VARIATION_ID",
        "PLATFORM"
),

/*---------------------------------------------------------------------------
  3) Bounces
---------------------------------------------------------------------------*/
bounce_events AS (
    SELECT
        "APP_GROUP_ID",
        "CAMPAIGN_ID",
        "MESSAGE_VARIATION_ID",
        "PLATFORM",
        COUNT(*)                              AS push_notification_bounced,
        COUNT(DISTINCT "USER_ID")             AS unique_push_notification_bounced
    FROM "BRAZE_USER_EVENT_DEMO_DATASET"."PUBLIC"."USERS_MESSAGES_PUSHNOTIFICATION_BOUNCE_VIEW", params
    WHERE "TIME" BETWEEN params.window_start AND params.window_end - 1
    GROUP BY
        "APP_GROUP_ID",
        "CAMPAIGN_ID",
        "MESSAGE_VARIATION_ID",
        "PLATFORM"
),

/*---------------------------------------------------------------------------
  4) Opens
     (open view does not contain APP_GROUP_ID; set to NULL)
---------------------------------------------------------------------------*/
open_events AS (
    SELECT
        NULL                                   AS APP_GROUP_ID,
        "CAMPAIGN_ID",
        "MESSAGE_VARIATION_ID",
        "PLATFORM",
        COUNT(*)                               AS push_notification_open,
        COUNT(DISTINCT "USER_ID")              AS unique_push_notification_opened
    FROM "BRAZE_USER_EVENT_DEMO_DATASET"."PUBLIC"."USERS_MESSAGES_PUSHNOTIFICATION_OPEN_VIEW", params
    WHERE "TIME" BETWEEN params.window_start AND params.window_end - 1
    GROUP BY
        "CAMPAIGN_ID",
        "MESSAGE_VARIATION_ID",
        "PLATFORM"
),

/*---------------------------------------------------------------------------
  5) Influenced-Opens
---------------------------------------------------------------------------*/
influenced_open_events AS (
    SELECT
        NULL                                   AS APP_GROUP_ID,
        "CAMPAIGN_ID",
        "MESSAGE_VARIATION_ID",
        "PLATFORM",
        COUNT(*)                               AS push_notification_influenced_open,
        COUNT(DISTINCT "USER_ID")              AS unique_push_notification_influenced_open
    FROM "BRAZE_USER_EVENT_DEMO_DATASET"."PUBLIC"."USERS_MESSAGES_PUSHNOTIFICATION_INFLUENCEDOPEN_VIEW", params
    WHERE "TIME" BETWEEN params.window_start AND params.window_end - 1
    GROUP BY
        "CAMPAIGN_ID",
        "MESSAGE_VARIATION_ID",
        "PLATFORM"
),

/*---------------------------------------------------------------------------
  6) Combine all metrics
---------------------------------------------------------------------------*/
combined AS (
    SELECT
        COALESCE(s."APP_GROUP_ID", b."APP_GROUP_ID", o.APP_GROUP_ID, i.APP_GROUP_ID)     AS "APP_GROUP_ID",
        COALESCE(s."CAMPAIGN_ID"  , b."CAMPAIGN_ID"  , o."CAMPAIGN_ID" , i."CAMPAIGN_ID") AS "CAMPAIGN_ID",
        COALESCE(s."MESSAGE_VARIATION_ID",
                 b."MESSAGE_VARIATION_ID",
                 o."MESSAGE_VARIATION_ID",
                 i."MESSAGE_VARIATION_ID")                                               AS "MESSAGE_VARIATION_ID",
        COALESCE(s."PLATFORM", b."PLATFORM", o."PLATFORM", i."PLATFORM")                 AS "PLATFORM",

        /* Sends */
        COALESCE( s.push_notification_sends , 0)  AS push_notification_sends,
        COALESCE( s.unique_push_notification_sends , 0)  AS unique_push_notification_sends,

        /* Bounces */
        COALESCE( b.push_notification_bounced , 0) AS push_notification_bounced,
        COALESCE( b.unique_push_notification_bounced , 0) AS unique_push_notification_bounced,

        /* Opens */
        COALESCE( o.push_notification_open , 0) AS push_notification_open,
        COALESCE( o.unique_push_notification_opened , 0) AS unique_push_notification_opened,

        /* Influenced opens */
        COALESCE( i.push_notification_influenced_open , 0) AS push_notification_influenced_open,
        COALESCE( i.unique_push_notification_influenced_open , 0) AS unique_push_notification_influenced_open
    FROM               send_events            s
    FULL OUTER JOIN    bounce_events          b  ON s."APP_GROUP_ID"         = b."APP_GROUP_ID"
                                                 AND s."CAMPAIGN_ID"          = b."CAMPAIGN_ID"
                                                 AND s."MESSAGE_VARIATION_ID" = b."MESSAGE_VARIATION_ID"
                                                 AND s."PLATFORM"             = b."PLATFORM"

    FULL OUTER JOIN    open_events            o  ON COALESCE(s."CAMPAIGN_ID", b."CAMPAIGN_ID")          = o."CAMPAIGN_ID"
                                                 AND COALESCE(s."MESSAGE_VARIATION_ID", b."MESSAGE_VARIATION_ID") = o."MESSAGE_VARIATION_ID"
                                                 AND COALESCE(s."PLATFORM", b."PLATFORM")               = o."PLATFORM"

    FULL OUTER JOIN    influenced_open_events i  ON COALESCE(s."CAMPAIGN_ID", b."CAMPAIGN_ID", o."CAMPAIGN_ID")          = i."CAMPAIGN_ID"
                                                 AND COALESCE(s."MESSAGE_VARIATION_ID", b."MESSAGE_VARIATION_ID", o."MESSAGE_VARIATION_ID") = i."MESSAGE_VARIATION_ID"
                                                 AND COALESCE(s."PLATFORM", b."PLATFORM", o."PLATFORM")               = i."PLATFORM"
)

/*---------------------------------------------------------------------------
  7) Final result
---------------------------------------------------------------------------*/
SELECT *
FROM combined
ORDER BY
      COALESCE("APP_GROUP_ID", ''),
      "CAMPAIGN_ID",
      "MESSAGE_VARIATION_ID",
      "PLATFORM";