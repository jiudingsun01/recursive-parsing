WITH all_recent_events AS (
    SELECT "damage_property"        AS dmg,
           TO_TIMESTAMP_LTZ("event_begin_time" / 1000000) AS evt_ts
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2009
    WHERE "damage_property" IS NOT NULL
    
    UNION ALL
    SELECT "damage_property", TO_TIMESTAMP_LTZ("event_begin_time" / 1000000)
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2010
    WHERE "damage_property" IS NOT NULL
    
    UNION ALL
    SELECT "damage_property", TO_TIMESTAMP_LTZ("event_begin_time" / 1000000)
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2011
    WHERE "damage_property" IS NOT NULL
    
    UNION ALL
    SELECT "damage_property", TO_TIMESTAMP_LTZ("event_begin_time" / 1000000)
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2012
    WHERE "damage_property" IS NOT NULL
    
    UNION ALL
    SELECT "damage_property", TO_TIMESTAMP_LTZ("event_begin_time" / 1000000)
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2013
    WHERE "damage_property" IS NOT NULL
    
    UNION ALL
    SELECT "damage_property", TO_TIMESTAMP_LTZ("event_begin_time" / 1000000)
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2014
    WHERE "damage_property" IS NOT NULL
    
    UNION ALL
    SELECT "damage_property", TO_TIMESTAMP_LTZ("event_begin_time" / 1000000)
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2015
    WHERE "damage_property" IS NOT NULL
    
    UNION ALL
    SELECT "damage_property", TO_TIMESTAMP_LTZ("event_begin_time" / 1000000)
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2016
    WHERE "damage_property" IS NOT NULL
    
    UNION ALL
    SELECT "damage_property", TO_TIMESTAMP_LTZ("event_begin_time" / 1000000)
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2017
    WHERE "damage_property" IS NOT NULL
    
    UNION ALL
    SELECT "damage_property", TO_TIMESTAMP_LTZ("event_begin_time" / 1000000)
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2018
    WHERE "damage_property" IS NOT NULL
    
    UNION ALL
    SELECT "damage_property", TO_TIMESTAMP_LTZ("event_begin_time" / 1000000)
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2019
    WHERE "damage_property" IS NOT NULL
    
    UNION ALL
    SELECT "damage_property", TO_TIMESTAMP_LTZ("event_begin_time" / 1000000)
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2020
    WHERE "damage_property" IS NOT NULL
    
    UNION ALL
    SELECT "damage_property", TO_TIMESTAMP_LTZ("event_begin_time" / 1000000)
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2021
    WHERE "damage_property" IS NOT NULL
    
    UNION ALL
    SELECT "damage_property", TO_TIMESTAMP_LTZ("event_begin_time" / 1000000)
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2022
    WHERE "damage_property" IS NOT NULL
    
    UNION ALL
    SELECT "damage_property", TO_TIMESTAMP_LTZ("event_begin_time" / 1000000)
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2023
    WHERE "damage_property" IS NOT NULL
    
    UNION ALL
    SELECT "damage_property", TO_TIMESTAMP_LTZ("event_begin_time" / 1000000)
    FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2024
    WHERE "damage_property" IS NOT NULL
), top_100_damage AS (
    SELECT *
    FROM all_recent_events
    ORDER BY dmg DESC
    LIMIT 100
), month_counts AS (
    SELECT MONTH(evt_ts) AS month_num,
           COUNT(*)      AS events_in_month
    FROM top_100_damage
    GROUP BY MONTH(evt_ts)
)
SELECT MAX(events_in_month) AS "TOTAL_EVENTS"
FROM month_counts;