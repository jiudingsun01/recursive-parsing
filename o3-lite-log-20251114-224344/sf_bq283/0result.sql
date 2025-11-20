WITH active_stations AS (
    SELECT
        "station_id"
    FROM AUSTIN.AUSTIN_BIKESHARE.BIKESHARE_STATIONS
    WHERE LOWER("status") = 'active'
),
station_trip_stats AS (
    SELECT
        T."start_station_id"       AS "station_id",
        COUNT(*)                   AS "start_trip_count",
        AVG(T."duration_minutes")  AS "avg_duration_minutes"
    FROM AUSTIN.AUSTIN_BIKESHARE.BIKESHARE_TRIPS T
    JOIN active_stations S
      ON T."start_station_id" = S."station_id"
    GROUP BY
        T."start_station_id"
),
ranked_stats AS (
    SELECT
        "station_id",
        "start_trip_count",
        "avg_duration_minutes",
        DENSE_RANK() OVER (ORDER BY "start_trip_count" DESC)       AS "rank",
        SUM("start_trip_count") OVER ()                            AS "total_active_trips"
    FROM station_trip_stats
)
SELECT
    "station_id",
    "start_trip_count",
    ROUND("start_trip_count" / "total_active_trips" * 100, 4)      AS "percentage_of_active_start_trips",
    ROUND("avg_duration_minutes", 4)                               AS "avg_duration_minutes"
FROM ranked_stats
WHERE "rank" <= 15
ORDER BY
    "rank",
    "station_id";