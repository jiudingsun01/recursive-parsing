WITH filtered_trips AS (
    SELECT
        bt."trip_id",
        bt."duration_sec",
        TO_TIMESTAMP_NTZ(bt."start_date" / 1000000)             AS start_ts,  -- microseconds → seconds
        bt."start_station_name",
        bt."end_station_name",
        bt."bike_number",
        bt."subscriber_type",
        bt."member_birth_year",
        bt."member_gender",
        bt."start_station_id"
    FROM SAN_FRANCISCO_PLUS.SAN_FRANCISCO_BIKESHARE.BIKESHARE_TRIPS bt
    WHERE bt."start_station_name" IS NOT NULL
      AND bt."end_station_name"   IS NOT NULL
      AND bt."member_birth_year"  IS NOT NULL
      AND bt."member_gender"      IS NOT NULL
      -- keep trips whose start date is between 2017-07-01 and 2017-12-31 (inclusive)
      AND TO_DATE(TO_TIMESTAMP_NTZ(bt."start_date" / 1000000)) 
            BETWEEN '2017-07-01' AND '2017-12-31'
)
SELECT
    ft."trip_id",
    ft."duration_sec",
    TO_DATE(ft.start_ts)                                         AS "start_date",
    ft."start_station_name",
    CONCAT(ft."start_station_name", ' - ', ft."end_station_name") AS "route",
    ft."bike_number",
    ft."subscriber_type",
    ft."member_birth_year",
    (YEAR(CURRENT_DATE()) - CAST(ft."member_birth_year" AS INT))  AS "current_age",
    CASE
        WHEN (YEAR(CURRENT_DATE()) - CAST(ft."member_birth_year" AS INT)) < 40 
             THEN 'Young (<40 Y.O)'
        WHEN (YEAR(CURRENT_DATE()) - CAST(ft."member_birth_year" AS INT)) BETWEEN 40 AND 60 
             THEN 'Adult (40-60 Y.O)'
        ELSE 'Senior Adult (>60 Y.O)'
    END                                                          AS "age_class",
    ft."member_gender",
    COALESCE(br."name", 'Unknown')                               AS "region_name"
FROM filtered_trips ft
LEFT JOIN SAN_FRANCISCO_PLUS.SAN_FRANCISCO_BIKESHARE.BIKESHARE_STATION_INFO si
       ON si."station_id" = CAST(ft."start_station_id" AS TEXT)
LEFT JOIN SAN_FRANCISCO_PLUS.SAN_FRANCISCO_BIKESHARE.BIKESHARE_REGIONS br
       ON br."region_id" = si."region_id"
ORDER BY ft."duration_sec" DESC
LIMIT 5;