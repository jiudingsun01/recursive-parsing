SELECT 
    bt."trip_id"                                           AS "TRIP_ID",
    bt."duration_sec"                                      AS "DURATION_SEC",
    TO_TIMESTAMP_NTZ(bt."start_date" / 1000000)            AS "START_DATE",
    bt."start_station_name"                                AS "START_STATION_NAME",
    bt."start_station_name" || ' - ' || bt."end_station_name" 
                                                          AS "ROUTE",
    bt."bike_number"                                       AS "BIKE_NUMBER",
    bt."subscriber_type"                                   AS "SUBSCRIBER_TYPE",
    bt."member_birth_year"                                 AS "MEMBER_BIRTH_YEAR",
    EXTRACT(YEAR FROM CURRENT_DATE) - bt."member_birth_year"         
                                                          AS "AGE",
    CASE
        WHEN (EXTRACT(YEAR FROM CURRENT_DATE) - bt."member_birth_year") < 40 
            THEN 'Young (<40 Y.O)'
        WHEN (EXTRACT(YEAR FROM CURRENT_DATE) - bt."member_birth_year") BETWEEN 40 AND 60 
            THEN 'Adult (40-60 Y.O)'
        ELSE 'Senior Adult (>60 Y.O)'
    END                                                    AS "AGE_CLASS",
    bt."member_gender"                                     AS "MEMBER_GENDER",
    br."name"                                              AS "REGION_NAME"
FROM  
    "SAN_FRANCISCO_PLUS"."SAN_FRANCISCO_BIKESHARE"."BIKESHARE_TRIPS"          bt
JOIN 
    "SAN_FRANCISCO_PLUS"."SAN_FRANCISCO_BIKESHARE"."BIKESHARE_STATION_INFO"   bsi
        ON CAST(bt."start_station_id" AS STRING) = bsi."station_id"
LEFT JOIN 
    "SAN_FRANCISCO_PLUS"."SAN_FRANCISCO_BIKESHARE"."BIKESHARE_REGIONS"        br
        ON bsi."region_id" = br."region_id"
WHERE 
      bt."start_station_name" IS NOT NULL
  AND bt."member_birth_year" IS NOT NULL
  AND bt."member_gender" IS NOT NULL
  AND TO_DATE(TO_TIMESTAMP_NTZ(bt."start_date" / 1000000)) 
        BETWEEN '2017-07-01' AND '2017-12-31'
ORDER BY 
    bt."duration_sec" DESC
LIMIT 5;