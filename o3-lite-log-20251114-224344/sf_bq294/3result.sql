SELECT
    t."trip_id",
    t."duration_sec",
    TO_TIMESTAMP_NTZ(t."start_date" / 1000000)            AS "start_date",
    t."start_station_name",
    t."start_station_name" || ' - ' || t."end_station_name"  AS "route",
    t."bike_number",
    t."subscriber_type",
    t."member_birth_year",
    (EXTRACT(year FROM CURRENT_DATE()) - t."member_birth_year")          AS "age",
    CASE
        WHEN (EXTRACT(year FROM CURRENT_DATE()) - t."member_birth_year") < 40  THEN 'Young (<40 Y.O)'
        WHEN (EXTRACT(year FROM CURRENT_DATE()) - t."member_birth_year") <= 60 THEN 'Adult (40-60 Y.O)'
        ELSE 'Senior Adult (>60 Y.O)'
    END                                                               AS "age_class",
    t."member_gender",
    r."name"                                                          AS "region_name"
FROM
    SAN_FRANCISCO_PLUS.SAN_FRANCISCO_BIKESHARE.BIKESHARE_TRIPS                 AS t
    LEFT JOIN SAN_FRANCISCO_PLUS.SAN_FRANCISCO_BIKESHARE.BIKESHARE_STATION_INFO AS si
        ON TO_VARCHAR(t."start_station_id") = si."station_id"
    LEFT JOIN SAN_FRANCISCO_PLUS.SAN_FRANCISCO_BIKESHARE.BIKESHARE_REGIONS      AS r
        ON si."region_id" = r."region_id"
WHERE
        -- Trip start date between 2017-07-01 and 2017-12-31 (inclusive)
        TO_DATE(TO_TIMESTAMP_NTZ(t."start_date" / 1000000)) BETWEEN '2017-07-01' AND '2017-12-31'
    -- Exclude records with missing required fields
    AND t."start_station_name" IS NOT NULL
    AND t."member_birth_year" IS NOT NULL
    AND t."member_gender" IS NOT NULL
ORDER BY
    t."duration_sec" DESC
LIMIT 5;