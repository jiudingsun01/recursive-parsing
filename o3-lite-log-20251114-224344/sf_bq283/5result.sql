WITH active_stations AS (
    SELECT "station_id"
    FROM AUSTIN.AUSTIN_BIKESHARE.BIKESHARE_STATIONS
    WHERE LOWER("status") = 'active'
), 

start_trips AS (
    SELECT 
        "start_station_id"        AS "station_id",
        "duration_minutes"
    FROM AUSTIN.AUSTIN_BIKESHARE.BIKESHARE_TRIPS
    WHERE "start_station_id" IS NOT NULL
), 

trips_at_active AS (
    SELECT 
        t."station_id",
        t."duration_minutes"
    FROM start_trips t
    INNER JOIN active_stations s
            ON t."station_id" = s."station_id"
), 

station_stats AS (
    SELECT
        "station_id",
        COUNT(*)                              AS total_start_trips,
        AVG("duration_minutes")               AS avg_duration_minutes
    FROM trips_at_active
    GROUP BY "station_id"
), 

overall_totals AS (
    SELECT SUM(total_start_trips) AS overall_trips
    FROM station_stats
), 

ranked_stations AS (
    SELECT
        ss."station_id",
        ss.total_start_trips,
        ss.avg_duration_minutes,
        (ss.total_start_trips / ot.overall_trips)                AS trip_percentage,
        RANK() OVER (ORDER BY ss.total_start_trips DESC)         AS rnk
    FROM station_stats ss
    CROSS JOIN overall_totals ot
)

SELECT
    "station_id",
    total_start_trips,
    ROUND(trip_percentage, 4)       AS trip_percentage,
    ROUND(avg_duration_minutes, 4)  AS avg_duration_minutes
FROM ranked_stations
WHERE rnk <= 15          -- include ties at the 15th rank
ORDER BY rnk;