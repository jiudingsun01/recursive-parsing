WITH all_recent_events AS (    --  Union the most recent 15 years of storm–event tables
    SELECT "event_begin_time"   AS event_time_micro ,
           "damage_property"    AS damage_property
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2009
    UNION ALL
    SELECT "event_begin_time", "damage_property" FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2010
    UNION ALL
    SELECT "event_begin_time", "damage_property" FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2011
    UNION ALL
    SELECT "event_begin_time", "damage_property" FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2012
    UNION ALL
    SELECT "event_begin_time", "damage_property" FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2013
    UNION ALL
    SELECT "event_begin_time", "damage_property" FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2014
    UNION ALL
    SELECT "event_begin_time", "damage_property" FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2015
    UNION ALL
    SELECT "event_begin_time", "damage_property" FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2016
    UNION ALL
    SELECT "event_begin_time", "damage_property" FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2017
    UNION ALL
    SELECT "event_begin_time", "damage_property" FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2018
    UNION ALL
    SELECT "event_begin_time", "damage_property" FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2019
    UNION ALL
    SELECT "event_begin_time", "damage_property" FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2020
    UNION ALL
    SELECT "event_begin_time", "damage_property" FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2021
    UNION ALL
    SELECT "event_begin_time", "damage_property" FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2022
    UNION ALL
    SELECT "event_begin_time", "damage_property" FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2023
    UNION ALL
    SELECT "event_begin_time", "damage_property" FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2024
),                                                                 --  Keep only events within the last 15 years
filtered AS (
    SELECT
        DATE_TRUNC('month', TO_TIMESTAMP_NTZ(event_time_micro/1000000)) AS event_month,
        damage_property,
        ROW_NUMBER() OVER (ORDER BY damage_property DESC NULLS LAST)    AS rn
    FROM all_recent_events
    WHERE event_time_micro IS NOT NULL
      AND damage_property        IS NOT NULL
      AND TO_DATE(TO_TIMESTAMP_NTZ(event_time_micro/1000000))
          >= DATEADD(year, -15, CURRENT_DATE())
),                                                                  --  Top-100 by property damage
top_100 AS (
    SELECT event_month
    FROM   filtered
    WHERE  rn <= 100
),                                                                  --  Count events per month
month_counts AS (
    SELECT event_month,
           COUNT(*) AS event_cnt
    FROM   top_100
    GROUP  BY event_month
),                                                                  --  Identify the most affected month
max_month AS (
    SELECT event_month,
           event_cnt
    FROM   month_counts
    ORDER  BY event_cnt DESC
    LIMIT  1
)
--  Final answer: total number of events in the most affected month
SELECT event_cnt AS "TOTAL_EVENTS_IN_MOST_AFFECTED_MONTH"
FROM   max_month;