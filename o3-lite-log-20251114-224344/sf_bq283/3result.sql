WITH active_stations AS (
    -- All stations whose current status is 'active'
    SELECT "station_id"
    FROM AUSTIN.AUSTIN_BIKESHARE.BIKESHARE_STATIONS
    WHERE "status" = 'active'
),
station_trip_stats AS (
    -- Trip metrics for every active start-station
    SELECT
        t."start_station_id"               AS "station_id",
        COUNT(*)                           AS "total_start_trips",
        AVG(t."duration_minutes")          AS "avg_duration_minutes"
    FROM AUSTIN.AUSTIN_BIKESHARE.BIKESHARE_TRIPS   t
    JOIN active_stations                  s
      ON t."start_station_id" = s."station_id"
    GROUP BY t."start_station_id"
),
overall_start_trips AS (
    -- Total number of trips that began at any active station
    SELECT SUM("total_start_trips") AS "overall_trips"
    FROM station_trip_stats
),
ranked_stats AS (
    -- Add percentage of total and rank (dense) by trip count
    SELECT
        sts."station_id",
        sts."total_start_trips",
        100.0 * sts."total_start_trips" / ost."overall_trips"  AS "pct_of_total_trips",
        sts."avg_duration_minutes",
        DENSE_RANK() OVER (ORDER BY sts."total_start_trips" DESC) AS "rnk"
    FROM station_trip_stats  sts
    CROSS JOIN overall_start_trips ost
)
-- Keep all stations whose rank ≤ 15 (ties included)
SELECT
    "station_id",
    "total_start_trips",
    ROUND("pct_of_total_trips", 4)   AS "pct_of_total_trips",
    ROUND("avg_duration_minutes",4)  AS "avg_duration_minutes"
FROM ranked_stats
WHERE "rnk" <= 15
ORDER BY "rnk", "station_id";