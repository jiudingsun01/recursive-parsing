WITH active_stations AS (
    SELECT DISTINCT 
           "station_id"
    FROM AUSTIN.AUSTIN_BIKESHARE.BIKESHARE_STATIONS
    WHERE LOWER("status") = 'active'
),
active_trips AS (
    SELECT 
           t."start_station_id"  AS "station_id",
           t."duration_minutes"
    FROM AUSTIN.AUSTIN_BIKESHARE.BIKESHARE_TRIPS t
    JOIN active_stations s
      ON t."start_station_id" = s."station_id"
),
station_stats AS (
    SELECT
           "station_id",
           COUNT(*)                         AS "trip_count",
           AVG("duration_minutes")          AS "avg_duration"
    FROM active_trips
    GROUP BY "station_id"
),
tot AS (
    SELECT SUM("trip_count") AS "total_trips"
    FROM station_stats
),
ranked AS (
    SELECT
           ss."station_id",
           ss."trip_count",
           ss."avg_duration",
           (ss."trip_count" * 100.0) / t."total_trips" AS "trip_pct",
           RANK() OVER (ORDER BY ss."trip_count" DESC) AS "rnk"
    FROM station_stats ss
    CROSS JOIN tot t
)
SELECT
       "station_id",
       "trip_count",
       ROUND("trip_pct", 4)     AS "percentage_of_total_starting_trips",
       ROUND("avg_duration",4)  AS "average_trip_duration_minutes"
FROM ranked
WHERE "rnk" <= 15
ORDER BY "rnk";