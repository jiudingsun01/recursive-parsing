WITH driver_race_participations AS (          -- every race a driver actually started
    SELECT 
        r.year,
        r.round,
        res.driver_id,
        res.constructor_id
    FROM results AS res
    JOIN races   AS r ON r.race_id = res.race_id
),
gaps AS (                                      -- consecutive starts and the gap between them
    SELECT
        year,
        driver_id,
        round                             AS prev_round,
        constructor_id                    AS prev_constructor_id,
        LEAD(round)        OVER (PARTITION BY year, driver_id ORDER BY round)        AS next_round,
        LEAD(constructor_id) OVER (PARTITION BY year, driver_id ORDER BY round)      AS next_constructor_id
    FROM driver_race_participations
),
qualified_gaps AS (                           -- keep only hiatuses of 1-2 races with team swap
    SELECT
        year,
        driver_id,
        prev_round,
        next_round,
        prev_constructor_id,
        next_constructor_id,
        (next_round - prev_round - 1) AS missed_races
    FROM gaps
    WHERE next_round IS NOT NULL
      AND (next_round - prev_round - 1) BETWEEN 1 AND 2   -- missed < 3 races
      AND prev_constructor_id <> next_constructor_id      -- switched teams
),
missed_intervals AS (                         -- determine first & last missed round numbers
    SELECT
        year,
        driver_id,
        prev_constructor_id,
        next_constructor_id,
        missed_races,
        prev_round + 1                   AS first_missed_round,
        next_round - 1                   AS last_missed_round
    FROM qualified_gaps
)
SELECT
    ROUND(AVG(first_missed_round), 4) AS average_first_missed_round,
    ROUND(AVG(last_missed_round), 4)  AS average_last_missed_round
FROM missed_intervals;