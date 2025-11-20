WITH events AS (
    /*  Collect the necessary fields from each of the last 15 yearly storm‐event tables  */
    SELECT TO_TIMESTAMP_LTZ("event_begin_time"/1000000)                    AS evt_ts ,
           "damage_property"
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2010
    WHERE "damage_property" IS NOT NULL

    UNION ALL
    SELECT TO_TIMESTAMP_LTZ("event_begin_time"/1000000) , "damage_property"
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2011
    WHERE "damage_property" IS NOT NULL

    UNION ALL
    SELECT TO_TIMESTAMP_LTZ("event_begin_time"/1000000) , "damage_property"
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2012
    WHERE "damage_property" IS NOT NULL

    UNION ALL
    SELECT TO_TIMESTAMP_LTZ("event_begin_time"/1000000) , "damage_property"
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2013
    WHERE "damage_property" IS NOT NULL

    UNION ALL
    SELECT TO_TIMESTAMP_LTZ("event_begin_time"/1000000) , "damage_property"
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2014
    WHERE "damage_property" IS NOT NULL

    UNION ALL
    SELECT TO_TIMESTAMP_LTZ("event_begin_time"/1000000) , "damage_property"
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2015
    WHERE "damage_property" IS NOT NULL

    UNION ALL
    SELECT TO_TIMESTAMP_LTZ("event_begin_time"/1000000) , "damage_property"
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2016
    WHERE "damage_property" IS NOT NULL

    UNION ALL
    SELECT TO_TIMESTAMP_LTZ("event_begin_time"/1000000) , "damage_property"
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2017
    WHERE "damage_property" IS NOT NULL

    UNION ALL
    SELECT TO_TIMESTAMP_LTZ("event_begin_time"/1000000) , "damage_property"
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2018
    WHERE "damage_property" IS NOT NULL

    UNION ALL
    SELECT TO_TIMESTAMP_LTZ("event_begin_time"/1000000) , "damage_property"
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2019
    WHERE "damage_property" IS NOT NULL

    UNION ALL
    SELECT TO_TIMESTAMP_LTZ("event_begin_time"/1000000) , "damage_property"
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2020
    WHERE "damage_property" IS NOT NULL

    UNION ALL
    SELECT TO_TIMESTAMP_LTZ("event_begin_time"/1000000) , "damage_property"
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2021
    WHERE "damage_property" IS NOT NULL

    UNION ALL
    SELECT TO_TIMESTAMP_LTZ("event_begin_time"/1000000) , "damage_property"
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2022
    WHERE "damage_property" IS NOT NULL

    UNION ALL
    SELECT TO_TIMESTAMP_LTZ("event_begin_time"/1000000) , "damage_property"
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2023
    WHERE "damage_property" IS NOT NULL

    UNION ALL
    SELECT TO_TIMESTAMP_LTZ("event_begin_time"/1000000) , "damage_property"
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2024
    WHERE "damage_property" IS NOT NULL
), recent_15yrs AS (
    /*  Keep only events whose timestamps are within the last 15 years  */
    SELECT *
    FROM events
    WHERE evt_ts >= DATEADD(year , -15 , CURRENT_TIMESTAMP())
), top_100_damage AS (
    /*  Top 100 events by property damage  */
    SELECT *
    FROM recent_15yrs
    ORDER BY "damage_property" DESC
    LIMIT 100
), month_counts AS (
    /*  Count how many of those top events occurred in each calendar month (1–12)  */
    SELECT EXTRACT(month FROM evt_ts) AS month_no ,
           COUNT(*)                  AS event_cnt
    FROM   top_100_damage
    GROUP  BY month_no
)
SELECT MAX(event_cnt) AS "TOTAL_EVENTS_IN_MOST_AFFECTED_MONTH"
FROM   month_counts;