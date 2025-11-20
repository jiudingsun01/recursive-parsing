WITH union_events AS (   -- Gather the last-15-year storm events from each yearly table
    SELECT "event_begin_time", "damage_property"
      FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS."STORMS_2010"
    UNION ALL SELECT "event_begin_time", "damage_property" FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS."STORMS_2011"
    UNION ALL SELECT "event_begin_time", "damage_property" FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS."STORMS_2012"
    UNION ALL SELECT "event_begin_time", "damage_property" FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS."STORMS_2013"
    UNION ALL SELECT "event_begin_time", "damage_property" FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS."STORMS_2014"
    UNION ALL SELECT "event_begin_time", "damage_property" FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS."STORMS_2015"
    UNION ALL SELECT "event_begin_time", "damage_property" FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS."STORMS_2016"
    UNION ALL SELECT "event_begin_time", "damage_property" FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS."STORMS_2017"
    UNION ALL SELECT "event_begin_time", "damage_property" FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS."STORMS_2018"
    UNION ALL SELECT "event_begin_time", "damage_property" FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS."STORMS_2019"
    UNION ALL SELECT "event_begin_time", "damage_property" FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS."STORMS_2020"
    UNION ALL SELECT "event_begin_time", "damage_property" FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS."STORMS_2021"
    UNION ALL SELECT "event_begin_time", "damage_property" FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS."STORMS_2022"
    UNION ALL SELECT "event_begin_time", "damage_property" FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS."STORMS_2023"
    UNION ALL SELECT "event_begin_time", "damage_property" FROM NOAA_DATA.NOAA_HISTORIC_SEVERE_STORMS."STORMS_2024"
),
recent_events AS (       -- keep only events within the last 15 years and with non-null damage
    SELECT
        "event_begin_time",
        "damage_property",
        EXTRACT(MONTH FROM TO_TIMESTAMP_LTZ("event_begin_time"/1000000)) AS "event_month"
    FROM union_events
    WHERE "event_begin_time" IS NOT NULL
      AND "damage_property"     IS NOT NULL
      AND TO_TIMESTAMP_LTZ("event_begin_time"/1000000) >= DATEADD(year, -15, CURRENT_DATE())
),
top_100 AS (             -- top 100 events by property damage
    SELECT *
    FROM recent_events
    QUALIFY ROW_NUMBER() OVER (ORDER BY "damage_property" DESC) <= 100
),
month_counts AS (        -- count how many of those top 100 fall in each month
    SELECT
        "event_month",
        COUNT(*) AS "event_total"
    FROM top_100
    GROUP BY "event_month"
)
-- final answer: total number of events in the most affected month
SELECT MAX("event_total") AS "total_events_in_most_affected_month"
FROM month_counts;