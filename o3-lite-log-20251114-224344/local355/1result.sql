WITH participations AS (
    SELECT
        r."year",
        r."round" AS round_no,
        res.driver_id,
        res.constructor_id,
        LAG(r."round") OVER (PARTITION BY res.driver_id, r."year" ORDER BY r."round")         AS prev_round,
        LAG(res.constructor_id) OVER (PARTITION BY res.driver_id, r."year" ORDER BY r."round") AS prev_constructor
    FROM results AS res
    JOIN races   AS r
      ON r.race_id = res.race_id
),
gaps AS (
    /*  identify every consecutive-race gap (hiatus) that fulfils:
        1. driver missed 1 or 2 races (gap < 3)
        2. constructor before ≠ constructor after (team change)          */
    SELECT
        driver_id,
        "year",
        prev_round + 1              AS first_missed_round,
        round_no  - 1               AS last_missed_round
    FROM participations
    WHERE prev_round IS NOT NULL
      AND (round_no - prev_round - 1) BETWEEN 1 AND 2     -- missed < 3 races
      AND prev_constructor <> constructor_id              -- switched teams
)
SELECT
    ROUND(AVG(first_missed_round), 4) AS avg_first_round_missed,
    ROUND(AVG(last_missed_round), 4)  AS avg_last_round_missed
FROM gaps;