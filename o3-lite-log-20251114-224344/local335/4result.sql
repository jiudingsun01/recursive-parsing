WITH driver_constructor_points AS (
    /* 1.  Points each driver scored for every constructor in each season (since 2001) */
    SELECT
        r."year",
        res."driver_id",
        res."constructor_id",
        SUM(res."points") AS points
    FROM results AS res
    JOIN races   AS r  ON r."race_id" = res."race_id"
    WHERE r."year" >= 2001
    GROUP BY r."year", res."driver_id", res."constructor_id"
),
driver_year_points AS (
    /* 2.  For every driver–season pair keep the constructor with which he scored most points
           (this guarantees one row per driver–season and gives us the constructor link) */
    SELECT
        dcp1."year",
        dcp1."driver_id",
        dcp1."constructor_id",
        dcp1."points"
    FROM driver_constructor_points AS dcp1
    JOIN (
        SELECT
            "year",
            "driver_id",
            MAX(points) AS max_points
        FROM driver_constructor_points
        GROUP BY "year", "driver_id"
    ) AS mx
    ON  mx."year"       = dcp1."year"
    AND mx."driver_id"  = dcp1."driver_id"
    AND mx.max_points   = dcp1.points
),
min_point_per_year AS (
    /* 3.  Lowest season-total among all point-scoring drivers each year */
    SELECT
        "year",
        MIN(points) AS min_points
    FROM driver_year_points
    WHERE points > 0
    GROUP BY "year"
),
lowest_scoring_drivers AS (
    /* 4.  Drivers (and their constructors) who have that minimum in a season */
    SELECT
        dyp."year",
        dyp."constructor_id"
    FROM driver_year_points AS dyp
    JOIN min_point_per_year AS mp
      ON mp."year" = dyp."year"
     AND mp.min_points = dyp.points
)
SELECT
    c."name"                                   AS constructor,
    COUNT(DISTINCT lsd."year")                 AS seasons_with_lowest_scoring_driver
FROM lowest_scoring_drivers AS lsd
JOIN constructors AS c
  ON c."constructor_id" = lsd."constructor_id"
GROUP BY lsd."constructor_id"
ORDER BY seasons_with_lowest_scoring_driver DESC,
         constructor ASC
LIMIT 5;