WITH driver_participations AS (
    /* one row per driver-year-round with the constructor he actually raced for */
    SELECT
        r.year               AS season_year,
        r.round              AS round,
        res.driver_id,
        MIN(res.constructor_id) AS constructor_id          -- normally unique, MIN() safeguards
    FROM results AS res
    JOIN races   AS r  ON r.race_id = res.race_id
    GROUP BY res.driver_id, r.year, r.round
),
ordered_participations AS (
    /* order the races for every driver within a season and look at the previous start */
    SELECT
        driver_id,
        season_year,
        round,
        constructor_id,
        LAG(round)          OVER (PARTITION BY driver_id, season_year ORDER BY round) AS prev_round,
        LAG(constructor_id) OVER (PARTITION BY driver_id, season_year ORDER BY round) AS prev_constructor
    FROM driver_participations
),
gaps AS (
    /* every place where the difference in rounds > 1 means the driver missed races in between */
    SELECT
        driver_id,
        season_year,
        prev_constructor,
        constructor_id               AS next_constructor,
        prev_round + 1               AS first_missed_round,
        round - 1                    AS last_missed_round,
        (round - prev_round - 1)     AS missed_count
    FROM ordered_participations
    WHERE prev_round IS NOT NULL
      AND (round - prev_round) > 1           -- at least one race skipped
),
qualified_gaps AS (
    /* keep only hiatuses shorter than 3 races and with a team change across the gap */
    SELECT
        first_missed_round,
        last_missed_round
    FROM gaps
    WHERE missed_count < 3                   -- missed fewer than 3 races
      AND prev_constructor <> next_constructor
)
SELECT
    ROUND(AVG(first_missed_round), 4) AS avg_first_round_missed,
    ROUND(AVG(last_missed_round), 4)  AS avg_last_round_missed
FROM qualified_gaps;