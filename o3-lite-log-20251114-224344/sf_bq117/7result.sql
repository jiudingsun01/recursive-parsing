WITH union_storms AS (
    /* Combine the last 15 years of storm‐event tables */
    SELECT "event_begin_time", "damage_property"
      FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2010
    UNION ALL SELECT "event_begin_time", "damage_property" FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2011
    UNION ALL SELECT "event_begin_time", "damage_property" FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2012
    UNION ALL SELECT "event_begin_time", "damage_property" FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2013
    UNION ALL SELECT "event_begin_time", "damage_property" FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2014
    UNION ALL SELECT "event_begin_time", "damage_property" FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2015
    UNION ALL SELECT "event_begin_time", "damage_property" FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2016
    UNION ALL SELECT "event_begin_time", "damage_property" FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2017
    UNION ALL SELECT "event_begin_time", "damage_property" FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2018
    UNION ALL SELECT "event_begin_time", "damage_property" FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2019
    UNION ALL SELECT "event_begin_time", "damage_property" FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2020
    UNION ALL SELECT "event_begin_time", "damage_property" FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2021
    UNION ALL SELECT "event_begin_time", "damage_property" FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2022
    UNION ALL SELECT "event_begin_time", "damage_property" FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2023
    UNION ALL SELECT "event_begin_time", "damage_property" FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2024
), recent_storms AS (
    /* Keep only events within the last 15 years and with non-null property damage */
    SELECT
        TO_TIMESTAMP_LTZ("event_begin_time" / 1000000)           AS evt_ts,
        TRY_TO_NUMBER("damage_property")                         AS dmg_prop
    FROM union_storms
    WHERE "event_begin_time" IS NOT NULL
      AND TRY_TO_NUMBER("damage_property") IS NOT NULL
      AND TO_DATE(TO_TIMESTAMP_LTZ("event_begin_time" / 1000000))
            >= DATEADD(year, -15, CURRENT_DATE())
), top_100 AS (
    /* Select the 100 events with the greatest property damage */
    SELECT *
    FROM recent_storms
    QUALIFY ROW_NUMBER() OVER (ORDER BY dmg_prop DESC) <= 100
), month_counts AS (
    /* Count events per calendar month */
    SELECT
        EXTRACT(month FROM evt_ts)            AS month_num,
        COUNT(*)                              AS events_in_month
    FROM top_100
    GROUP BY month_num
), max_month AS (
    /* Identify the month(s) with the maximum number of events */
    SELECT
        month_num,
        events_in_month,
        RANK() OVER (ORDER BY events_in_month DESC) AS rk
    FROM month_counts
)
SELECT
    events_in_month AS "TOTAL_SEVERE_STORM_EVENTS_IN_MOST_AFFECTED_MONTH"
FROM max_month
WHERE rk = 1;