WITH "ALL_EVENTS" AS (

    /*  Union of the last 15 years of severe-storm event tables (2009-2023)  */
    SELECT "event_begin_time"  AS "evt_time",
           "damage_property"   AS "damage"
    FROM "NOAA_DATA"."NOAA_HISTORIC_SEVERE_STORMS"."STORMS_2009"  UNION ALL
    SELECT "event_begin_time","damage_property" FROM "NOAA_DATA"."NOAA_HISTORIC_SEVERE_STORMS"."STORMS_2010" UNION ALL
    SELECT "event_begin_time","damage_property" FROM "NOAA_DATA"."NOAA_HISTORIC_SEVERE_STORMS"."STORMS_2011" UNION ALL
    SELECT "event_begin_time","damage_property" FROM "NOAA_DATA"."NOAA_HISTORIC_SEVERE_STORMS"."STORMS_2012" UNION ALL
    SELECT "event_begin_time","damage_property" FROM "NOAA_DATA"."NOAA_HISTORIC_SEVERE_STORMS"."STORMS_2013" UNION ALL
    SELECT "event_begin_time","damage_property" FROM "NOAA_DATA"."NOAA_HISTORIC_SEVERE_STORMS"."STORMS_2014" UNION ALL
    SELECT "event_begin_time","damage_property" FROM "NOAA_DATA"."NOAA_HISTORIC_SEVERE_STORMS"."STORMS_2015" UNION ALL
    SELECT "event_begin_time","damage_property" FROM "NOAA_DATA"."NOAA_HISTORIC_SEVERE_STORMS"."STORMS_2016" UNION ALL
    SELECT "event_begin_time","damage_property" FROM "NOAA_DATA"."NOAA_HISTORIC_SEVERE_STORMS"."STORMS_2017" UNION ALL
    SELECT "event_begin_time","damage_property" FROM "NOAA_DATA"."NOAA_HISTORIC_SEVERE_STORMS"."STORMS_2018" UNION ALL
    SELECT "event_begin_time","damage_property" FROM "NOAA_DATA"."NOAA_HISTORIC_SEVERE_STORMS"."STORMS_2019" UNION ALL
    SELECT "event_begin_time","damage_property" FROM "NOAA_DATA"."NOAA_HISTORIC_SEVERE_STORMS"."STORMS_2020" UNION ALL
    SELECT "event_begin_time","damage_property" FROM "NOAA_DATA"."NOAA_HISTORIC_SEVERE_STORMS"."STORMS_2021" UNION ALL
    SELECT "event_begin_time","damage_property" FROM "NOAA_DATA"."NOAA_HISTORIC_SEVERE_STORMS"."STORMS_2022" UNION ALL
    SELECT "event_begin_time","damage_property" FROM "NOAA_DATA"."NOAA_HISTORIC_SEVERE_STORMS"."STORMS_2023"

), "TOP_DAMAGE" AS (

    /*  Pick the 100 events with the greatest property damage  */
    SELECT 
        "evt_time",
        "damage",
        MONTH( TO_TIMESTAMP_LTZ("evt_time" / 1000000) ) AS "event_month"
    FROM "ALL_EVENTS"
    WHERE "damage" IS NOT NULL
    QUALIFY ROW_NUMBER() OVER (ORDER BY "damage" DESC) <= 100

), "MONTH_COUNTS" AS (

    /*  Count how many of those top-damage events fall in each month  */
    SELECT 
        "event_month",
        COUNT(*) AS "event_count"
    FROM "TOP_DAMAGE"
    GROUP BY "event_month"

)

SELECT 
    MAX("event_count") AS "most_affected_month_event_total"
FROM "MONTH_COUNTS";