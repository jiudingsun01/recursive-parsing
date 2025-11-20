WITH active_stations AS (
    /* 1.  Gather IDs of stations whose current status is active             */
    SELECT
        "station_id"
    FROM
        AUSTIN.AUSTIN_BIKESHARE.BIKESHARE_STATIONS
    WHERE
        UPPER("status") = 'ACTIVE'
),
station_trip_stats AS (
    /* 2.  Trip statistics for those active stations                         */
    SELECT
        "start_station_id"          AS station_id,
        COUNT(*)                    AS total_start_trips,
        AVG("duration_minutes")     AS avg_trip_duration_minutes
    FROM
        AUSTIN.AUSTIN_BIKESHARE.BIKESHARE_TRIPS
    WHERE
        "start_station_id" IN (SELECT "station_id" FROM active_stations)
    GROUP BY
        "start_station_id"
),
total_active_trips AS (
    /* 3.  Overall number of trips that start from ANY active station        */
    SELECT
        SUM(total_start_trips) AS grand_total_trips
    FROM
        station_trip_stats
),
ranked_stations AS (
    /* 4.  Rank stations by trip count (dense rank keeps ties together)      */
    SELECT
        s.station_id,
        s.total_start_trips,
        s.avg_trip_duration_minutes,
        DENSE_RANK() OVER (ORDER BY s.total_start_trips DESC) AS trip_rank
    FROM
        station_trip_stats AS s
)
SELECT
    r.station_id,
    r.total_start_trips,
    ROUND((r.total_start_trips / t.grand_total_trips) * 100, 4) AS percentage_of_total_trips,
    ROUND(r.avg_trip_duration_minutes, 4)                       AS average_trip_duration_minutes
FROM
    ranked_stations  AS r
    CROSS JOIN total_active_trips AS t
WHERE
    r.trip_rank <= 15                 /* keep top-15 ranks, including ties */
ORDER BY
    r.trip_rank,
    r.station_id;