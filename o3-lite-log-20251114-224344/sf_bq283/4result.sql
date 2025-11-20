WITH active_stations AS (
    SELECT
        "station_id"
    FROM
        AUSTIN.AUSTIN_BIKESHARE.BIKESHARE_STATIONS
    WHERE
        LOWER("status") = 'active'          -- keep only currently-active stations
), station_trip_stats AS (
    /* trips that START at an active station */
    SELECT
        t."start_station_id"          AS "station_id",
        COUNT(*)                      AS "total_starting_trips",
        AVG(t."duration_minutes")     AS "avg_trip_duration_minutes"
    FROM
        AUSTIN.AUSTIN_BIKESHARE.BIKESHARE_TRIPS  t
        JOIN active_stations s
              ON t."start_station_id" = s."station_id"
    GROUP BY
        t."start_station_id"
), ranked_stats AS (
    /* add overall total, percentage, and rank (ties share the same rank) */
    SELECT
        ss."station_id",
        ss."total_starting_trips",
        ROUND(
            ss."total_starting_trips" /
            SUM(ss."total_starting_trips") OVER () * 100, 4
        )                              AS "percent_of_active_station_trips",
        ROUND(ss."avg_trip_duration_minutes", 4)  AS "avg_trip_duration_minutes",
        RANK() OVER (ORDER BY ss."total_starting_trips" DESC) AS "rnk"
    FROM
        station_trip_stats ss
)
SELECT
    "station_id",
    "total_starting_trips",
    "percent_of_active_station_trips",
    "avg_trip_duration_minutes"
FROM
    ranked_stats
WHERE
    "rnk" <= 15               -- keep top 15 ranks (includes ties)
ORDER BY
    "rnk",
    "station_id";