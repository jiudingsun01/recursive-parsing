SELECT
       t."trip_id",
       t."duration_sec",
       TO_TIMESTAMP_LTZ(t."start_date"/1e6)           AS "start_timestamp",
       TO_DATE(TO_TIMESTAMP_LTZ(t."start_date"/1e6))  AS "start_date",
       t."start_station_name",
       t."start_station_name" || ' - ' || t."end_station_name"  AS "route",
       t."bike_number",
       t."subscriber_type",
       t."member_birth_year",
       (EXTRACT(YEAR FROM CURRENT_DATE) - t."member_birth_year")     AS "member_age",
       CASE
            WHEN (EXTRACT(YEAR FROM CURRENT_DATE) - t."member_birth_year") < 40  THEN 'Young (<40 Y.O)'
            WHEN (EXTRACT(YEAR FROM CURRENT_DATE) - t."member_birth_year") BETWEEN 40 AND 60 THEN 'Adult (40-60 Y.O)'
            ELSE 'Senior Adult (>60 Y.O)'
       END                                                           AS "age_classification",
       t."member_gender",
       r."name"                                                      AS "region_name"
FROM   SAN_FRANCISCO_PLUS.SAN_FRANCISCO_BIKESHARE.BIKESHARE_TRIPS         AS t
JOIN   SAN_FRANCISCO_PLUS.SAN_FRANCISCO_BIKESHARE.BIKESHARE_STATION_INFO  AS si
       ON si."station_id" = TO_VARCHAR(t."start_station_id")
LEFT JOIN SAN_FRANCISCO_PLUS.SAN_FRANCISCO_BIKESHARE.BIKESHARE_REGIONS    AS r
       ON si."region_id" = r."region_id"
WHERE  t."start_station_name" IS NOT NULL
  AND  t."member_birth_year"  IS NOT NULL
  AND  t."member_gender"      IS NOT NULL
  AND  TO_DATE(TO_TIMESTAMP_LTZ(t."start_date"/1e6)) BETWEEN '2017-07-01' AND '2017-12-31'
ORDER  BY t."duration_sec" DESC
LIMIT  5;