SELECT
    T."trip_id"                                            AS "TRIP_ID",
    T."duration_sec"                                       AS "DURATION_SEC",
    TO_TIMESTAMP(T."start_date"/1000000)                   AS "START_DATE",
    T."start_station_name"                                 AS "START_STATION_NAME",
    T."start_station_name" || ' - ' || T."end_station_name"AS "ROUTE",
    T."bike_number"                                        AS "BIKE_NUMBER",
    T."subscriber_type"                                    AS "SUBSCRIBER_TYPE",
    CAST(T."member_birth_year" AS INTEGER)                 AS "MEMBER_BIRTH_YEAR",
    (YEAR(CURRENT_DATE) - CAST(T."member_birth_year" AS INTEGER)) 
                                                          AS "CURRENT_AGE",
    CASE
        WHEN (YEAR(CURRENT_DATE) - CAST(T."member_birth_year" AS INTEGER)) < 40 
             THEN 'Young (<40 Y.O)'
        WHEN (YEAR(CURRENT_DATE) - CAST(T."member_birth_year" AS INTEGER)) BETWEEN 40 AND 60 
             THEN 'Adult (40-60 Y.O)'
        ELSE 'Senior Adult (>60 Y.O)'
    END                                                    AS "AGE_CLASS",
    T."member_gender"                                      AS "MEMBER_GENDER",
    R."name"                                               AS "REGION_NAME"
FROM
    SAN_FRANCISCO_PLUS.SAN_FRANCISCO_BIKESHARE.BIKESHARE_TRIPS            AS T
    INNER JOIN SAN_FRANCISCO_PLUS.SAN_FRANCISCO_BIKESHARE.BIKESHARE_STATION_INFO  AS SI
        ON SI."station_id" = TO_CHAR(T."start_station_id")
    LEFT JOIN SAN_FRANCISCO_PLUS.SAN_FRANCISCO_BIKESHARE.BIKESHARE_REGIONS        AS R
        ON R."region_id" = SI."region_id"
WHERE
        TO_DATE(TO_TIMESTAMP(T."start_date"/1000000)) BETWEEN '2017-07-01' AND '2017-12-31'
    AND T."start_station_name" IS NOT NULL
    AND TRIM(T."start_station_name") <> ''
    AND T."member_birth_year" IS NOT NULL
    AND T."member_gender" IS NOT NULL
    AND TRIM(T."member_gender") <> ''
ORDER BY
    T."duration_sec" DESC
LIMIT 5;