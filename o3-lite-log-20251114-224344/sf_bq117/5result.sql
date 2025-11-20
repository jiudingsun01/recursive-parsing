WITH events AS (

    /*  1. Gather events from each yearly table (2010-2024) and keep only those
          with a non-NULL property damage value.  Convert the micro-second
          “event_begin_time” to a proper timestamp for month/year extraction. */

    SELECT TO_TIMESTAMP_LTZ("event_begin_time" / 1000000) AS event_ts,
           "damage_property"
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2010
    WHERE "damage_property" IS NOT NULL

    UNION ALL
    SELECT TO_TIMESTAMP_LTZ("event_begin_time" / 1000000), "damage_property"
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2011
    WHERE "damage_property" IS NOT NULL

    UNION ALL
    SELECT TO_TIMESTAMP_LTZ("event_begin_time" / 1000000), "damage_property"
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2012
    WHERE "damage_property" IS NOT NULL

    UNION ALL
    SELECT TO_TIMESTAMP_LTZ("event_begin_time" / 1000000), "damage_property"
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2013
    WHERE "damage_property" IS NOT NULL

    UNION ALL
    SELECT TO_TIMESTAMP_LTZ("event_begin_time" / 1000000), "damage_property"
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2014
    WHERE "damage_property" IS NOT NULL

    UNION ALL
    SELECT TO_TIMESTAMP_LTZ("event_begin_time" / 1000000), "damage_property"
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2015
    WHERE "damage_property" IS NOT NULL

    UNION ALL
    SELECT TO_TIMESTAMP_LTZ("event_begin_time" / 1000000), "damage_property"
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2016
    WHERE "damage_property" IS NOT NULL

    UNION ALL
    SELECT TO_TIMESTAMP_LTZ("event_begin_time" / 1000000), "damage_property"
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2017
    WHERE "damage_property" IS NOT NULL

    UNION ALL
    SELECT TO_TIMESTAMP_LTZ("event_begin_time" / 1000000), "damage_property"
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2018
    WHERE "damage_property" IS NOT NULL

    UNION ALL
    SELECT TO_TIMESTAMP_LTZ("event_begin_time" / 1000000), "damage_property"
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2019
    WHERE "damage_property" IS NOT NULL

    UNION ALL
    SELECT TO_TIMESTAMP_LTZ("event_begin_time" / 1000000), "damage_property"
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2020
    WHERE "damage_property" IS NOT NULL

    UNION ALL
    SELECT TO_TIMESTAMP_LTZ("event_begin_time" / 1000000), "damage_property"
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2021
    WHERE "damage_property" IS NOT NULL

    UNION ALL
    SELECT TO_TIMESTAMP_LTZ("event_begin_time" / 1000000), "damage_property"
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2022
    WHERE "damage_property" IS NOT NULL

    UNION ALL
    SELECT TO_TIMESTAMP_LTZ("event_begin_time" / 1000000), "damage_property"
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2023
    WHERE "damage_property" IS NOT NULL

    UNION ALL
    SELECT TO_TIMESTAMP_LTZ("event_begin_time" / 1000000), "damage_property"
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2024
    WHERE "damage_property" IS NOT NULL
),

/* 2. Keep only events from the most recent 15 years (inclusive). */
recent_events AS (
    SELECT 
        event_ts,
        "damage_property"      AS damage_prop,
        MONTH(event_ts)        AS evt_month
    FROM events
    WHERE YEAR(event_ts) >= YEAR(CURRENT_DATE()) - 14          -- past 15 years
),

/* 3. Pick the 100 events with the highest property damage. */
top_100 AS (
    SELECT *
    FROM recent_events
    ORDER BY damage_prop DESC
    LIMIT 100
),

/* 4. Count events by month within those top-damage events. */
month_counts AS (
    SELECT 
        evt_month,
        COUNT(*) AS month_event_count
    FROM top_100
    GROUP BY evt_month
),

/* 5. Identify the month with the maximum number of events. */
max_month AS (
    SELECT 
        evt_month,
        month_event_count,
        ROW_NUMBER() OVER (ORDER BY month_event_count DESC) AS rn
    FROM month_counts
)

-- 6. Return the total number of events that occurred in that most affected month.
SELECT 
    month_event_count AS "TOTAL_EVENTS_IN_MOST_AFFECTED_MONTH"
FROM max_month
WHERE rn = 1;