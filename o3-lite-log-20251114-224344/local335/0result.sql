WITH last_races AS (
    /* final round (last race) of every season since 2001 */
    SELECT r.year,
           r.race_id
    FROM races r
    JOIN (
        SELECT year, MAX(round) AS max_round
        FROM races
        WHERE year >= 2001
        GROUP BY year
    ) mr
      ON mr.year = r.year
     AND mr.max_round = r.round
),
points_data AS (
    /* drivers’ season-total points taken from the final race standings;
       keep only drivers who scored at least 1 point */
    SELECT lr.year,
           ds.driver_id,
           ds.points
    FROM driver_standings ds
    JOIN last_races lr
      ON lr.race_id = ds.race_id
    WHERE ds.points > 0
),
min_points_per_year AS (
    /* the minimum points among point-scoring drivers each season */
    SELECT year,
           MIN(points) AS min_points
    FROM points_data
    GROUP BY year
),
min_scoring_drivers AS (
    /* drivers whose season total equals that minimum */
    SELECT pd.year,
           pd.driver_id
    FROM points_data pd
    JOIN min_points_per_year mp
      ON mp.year = pd.year
     AND mp.min_points = pd.points
),
driver_constructors AS (
    /* constructor of each driver at the final race of the season */
    SELECT lr.year,
           r.driver_id,
           r.constructor_id
    FROM last_races lr
    JOIN results r
      ON r.race_id = lr.race_id
),
min_driver_constructors AS (
    /* constructors that had at least one minimum-scoring driver in a season;
       count each season at most once per constructor */
    SELECT DISTINCT m.year,
           dc.constructor_id
    FROM min_scoring_drivers m
    JOIN driver_constructors dc
      ON dc.year = m.year
     AND dc.driver_id = m.driver_id
),
constructor_tallies AS (
    /* number of seasons (since 2001) in which each constructor had
       a driver with the fewest points among all point-scorers */
    SELECT c.name                           AS constructor,
           COUNT(mdc.year)                  AS seasons_with_min_scoring_driver
    FROM min_driver_constructors mdc
    JOIN constructors c
      ON c.constructor_id = mdc.constructor_id
    GROUP BY c.constructor_id
)
SELECT constructor,
       seasons_with_min_scoring_driver
FROM constructor_tallies
ORDER BY seasons_with_min_scoring_driver DESC,
         constructor
LIMIT 5;