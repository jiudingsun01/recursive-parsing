SELECT
    t."trip_id"                                           AS "trip_id",
    t."duration_sec"                                      AS "duration_sec",
    TO_DATE(TO_TIMESTAMP_NTZ(t."start_date"/1000000))     AS "start_date",
    t."start_station_name",
    CONCAT(t."start_station_name", ' - ', t."end_station_name") 
                                                         AS "route",
    t."bike_number",
    t."subscriber_type",
    t."member_birth_year",
    (YEAR(CURRENT_DATE) - CAST(t."member_birth_year" AS INT)) 
                                                         AS "age",
    CASE
        WHEN (YEAR(CURRENT_DATE) - CAST(t."member_birth_year" AS INT)) < 40 
             THEN 'Young (<40 Y.O)'
        WHEN (YEAR(CURRENT_DATE) - CAST(t."member_birth_year" AS INT)) BETWEEN 40 AND 60 
             THEN 'Adult (40-60 Y.O)'
        ELSE 'Senior Adult (>60 Y.O)'
    END                                                  AS "age_class",
    t."member_gender",
    COALESCE(r."name", 'Unknown')                        AS "region_name"
FROM
    "SAN_FRANCISCO_PLUS"."SAN_FRANCISCO_BIKESHARE"."BIKESHARE_TRIPS"            AS t
JOIN
    "SAN_FRANCISCO_PLUS"."SAN_FRANCISCO_BIKESHARE"."BIKESHARE_STATION_INFO"     AS s
        ON CAST(s."station_id" AS NUMBER) = t."start_station_id"
LEFT JOIN
    "SAN_FRANCISCO_PLUS"."SAN_FRANCISCO_BIKESHARE"."BIKESHARE_REGIONS"          AS r
        ON s."region_id" = r."region_id"
WHERE
      TO_DATE(TO_TIMESTAMP_NTZ(t."start_date" / 1000000)) BETWEEN '2017-07-01' AND '2017-12-31'
  AND t."start_station_name" IS NOT NULL
  AND t."member_birth_year" IS NOT NULL
  AND t."member_gender" IS NOT NULL
ORDER BY
    t."duration_sec" DESC
LIMIT 5;