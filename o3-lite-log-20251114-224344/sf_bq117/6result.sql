WITH unioned_events AS (

    -- 2010
    SELECT "event_begin_time",
           "damage_property"
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2010

    UNION ALL
    -- 2011
    SELECT "event_begin_time",
           "damage_property"
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2011

    UNION ALL
    -- 2012
    SELECT "event_begin_time",
           "damage_property"
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2012

    UNION ALL
    -- 2013
    SELECT "event_begin_time",
           "damage_property"
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2013

    UNION ALL
    -- 2014
    SELECT "event_begin_time",
           "damage_property"
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2014

    UNION ALL
    -- 2015
    SELECT "event_begin_time",
           "damage_property"
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2015

    UNION ALL
    -- 2016
    SELECT "event_begin_time",
           "damage_property"
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2016

    UNION ALL
    -- 2017
    SELECT "event_begin_time",
           "damage_property"
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2017

    UNION ALL
    -- 2018
    SELECT "event_begin_time",
           "damage_property"
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2018

    UNION ALL
    -- 2019
    SELECT "event_begin_time",
           "damage_property"
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2019

    UNION ALL
    -- 2020
    SELECT "event_begin_time",
           "damage_property"
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2020

    UNION ALL
    -- 2021
    SELECT "event_begin_time",
           "damage_property"
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2021

    UNION ALL
    -- 2022
    SELECT "event_begin_time",
           "damage_property"
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2022

    UNION ALL
    -- 2023
    SELECT "event_begin_time",
           "damage_property"
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2023

    UNION ALL
    -- 2024
    SELECT "event_begin_time",
           "damage_property"
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2024
),

-- Keep events that have a non-null property damage amount and derive their month
filtered_events AS (
    SELECT
        "event_begin_time",
        "damage_property",
        MONTH(TO_TIMESTAMP_LTZ("event_begin_time" / 1000000)) AS event_month
    FROM unioned_events
    WHERE "damage_property" IS NOT NULL
),

-- Select the 100 events with the highest property damage
top_100 AS (
    SELECT *
    FROM filtered_events
    ORDER BY "damage_property" DESC
    LIMIT 100
),

-- Count how many of these top events occurred in each month
month_counts AS (
    SELECT
        event_month,
        COUNT(*) AS event_count
    FROM top_100
    GROUP BY event_month
),

-- Identify the month with the maximum number of events
most_affected_month AS (
    SELECT
        event_month,
        event_count
    FROM month_counts
    ORDER BY event_count DESC, event_month
    LIMIT 1
)

-- Final result: total number of events in the most affected month
SELECT
    event_count AS "TOTAL_EVENTS_IN_MOST_AFFECTED_MONTH"
FROM most_affected_month;