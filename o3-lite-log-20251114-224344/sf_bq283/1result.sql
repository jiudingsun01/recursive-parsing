WITH active_stations AS (
    SELECT 
        "station_id"
    FROM AUSTIN.AUSTIN_BIKESHARE.BIKESHARE_STATIONS
    WHERE "status" = 'active'
),
station_trip_stats AS (
    SELECT
        t."start_station_id"              AS station_id,
        COUNT(*)                          AS total_starting_trips,
        AVG(t."duration_minutes")         AS avg_trip_duration_minutes
    FROM AUSTIN.AUSTIN_BIKESHARE.BIKESHARE_TRIPS t
    JOIN active_stations s
          ON t."start_station_id" = s."station_id"
    GROUP BY
        t."start_station_id"
),
ranked_stats AS (
    SELECT
        station_id,
        total_starting_trips,
        avg_trip_duration_minutes,
        100.0 * total_starting_trips / SUM(total_starting_trips) OVER () AS percentage_of_total_starting_trips,
        RANK() OVER (ORDER BY total_starting_trips DESC)                 AS station_rank
    FROM station_trip_stats
)
SELECT
    station_id                                         AS "STATION_ID",
    total_starting_trips                               AS "TOTAL_STARTING_TRIPS",
    ROUND(percentage_of_total_starting_trips, 4)       AS "PERCENTAGE_OF_TOTAL_TRIPS",
    ROUND(avg_trip_duration_minutes, 4)                AS "AVG_TRIP_DURATION_MINUTES"
FROM ranked_stats
WHERE station_rank <= 15
ORDER BY station_rank, station_id;