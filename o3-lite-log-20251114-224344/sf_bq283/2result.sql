WITH active_stations AS (
    SELECT 
        "station_id"
    FROM AUSTIN.AUSTIN_BIKESHARE.BIKESHARE_STATIONS
    WHERE LOWER("status") = 'active'
),
station_trip_stats AS (
    SELECT
        t."start_station_id" AS "station_id",
        COUNT(*) AS "total_start_trips",
        AVG(t."duration_minutes") AS "avg_trip_duration"
    FROM AUSTIN.AUSTIN_BIKESHARE.BIKESHARE_TRIPS t
    JOIN active_stations s
        ON t."start_station_id" = s."station_id"
    GROUP BY t."start_station_id"
),
overall_totals AS (
    SELECT 
        SUM("total_start_trips") AS "overall_trips"
    FROM station_trip_stats
),
ranked_stations AS (
    SELECT
        sts."station_id",
        sts."total_start_trips",
        ROUND(sts."total_start_trips" / ot."overall_trips" * 100, 4) AS "percentage_of_trips",
        ROUND(sts."avg_trip_duration", 4) AS "average_trip_duration_minutes",
        DENSE_RANK() OVER (ORDER BY sts."total_start_trips" DESC) AS "station_rank"
    FROM station_trip_stats sts
    CROSS JOIN overall_totals ot
)
SELECT
    "station_id",
    "total_start_trips",
    "percentage_of_trips",
    "average_trip_duration_minutes"
FROM ranked_stations
WHERE "station_rank" <= 15
ORDER BY "station_rank", "station_id";