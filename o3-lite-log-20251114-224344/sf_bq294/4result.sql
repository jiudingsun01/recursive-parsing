SELECT
    BT."trip_id",
    BT."duration_sec",
    TO_TIMESTAMP_LTZ(BT."start_date" / 1000000)                      AS "start_date",
    BT."start_station_name",
    BT."start_station_name" || ' - ' || BT."end_station_name"        AS "route",
    BT."bike_number",
    BT."subscriber_type",
    CAST(BT."member_birth_year" AS INTEGER)                          AS "member_birth_year",
    (EXTRACT(YEAR FROM CURRENT_DATE) 
        - CAST(BT."member_birth_year" AS INTEGER))                   AS "current_age",
    CASE
        WHEN (EXTRACT(YEAR FROM CURRENT_DATE) 
              - CAST(BT."member_birth_year" AS INTEGER)) < 40
             THEN 'Young (<40 Y.O)'
        WHEN (EXTRACT(YEAR FROM CURRENT_DATE) 
              - CAST(BT."member_birth_year" AS INTEGER)) BETWEEN 40 AND 60
             THEN 'Adult (40-60 Y.O)'
        ELSE 'Senior Adult (>60 Y.O)'
    END                                                              AS "age_classification",
    BT."member_gender",
    BR."name"                                                        AS "region_name"
FROM SAN_FRANCISCO_PLUS.SAN_FRANCISCO_BIKESHARE.BIKESHARE_TRIPS           BT
JOIN SAN_FRANCISCO_PLUS.SAN_FRANCISCO_BIKESHARE.BIKESHARE_STATION_INFO     SI
     ON CAST(BT."start_station_id" AS VARCHAR) = SI."station_id"
LEFT JOIN SAN_FRANCISCO_PLUS.SAN_FRANCISCO_BIKESHARE.BIKESHARE_REGIONS     BR
     ON SI."region_id" = BR."region_id"
WHERE BT."start_station_name" IS NOT NULL
  AND BT."member_birth_year"  IS NOT NULL
  AND BT."member_gender"      IS NOT NULL
  AND DATE(TO_TIMESTAMP_LTZ(BT."start_date" / 1000000))
        BETWEEN '2017-07-01' AND '2017-12-31'
ORDER BY BT."duration_sec" DESC
LIMIT 5;