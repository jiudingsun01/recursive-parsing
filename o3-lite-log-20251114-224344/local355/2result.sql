WITH ordered_drives AS (
    SELECT
        "year",
        "driver_id",
        "constructor_id",
        "first_round",
        "last_round",
        ROW_NUMBER() OVER (
            PARTITION BY "year", "driver_id"
            ORDER BY "first_round"
        ) AS rn
    FROM drives
),

-- pair every stint with the immediately-following stint of the same driver in the same year
paired_stints AS (
    SELECT
        d1."year",
        d1."driver_id",
        d1."constructor_id"        AS prev_constructor_id,
        d1."last_round"            AS prev_last_round,
        d2."constructor_id"        AS next_constructor_id,
        d2."first_round"           AS next_first_round,
        (d2."first_round" - d1."last_round" - 1) AS missed_count
    FROM ordered_drives d1
    JOIN ordered_drives d2
          ON d1."year"      = d2."year"
         AND d1."driver_id" = d2."driver_id"
         AND d2.rn          = d1.rn + 1          -- next stint
),

-- keep only those hiatuses that meet the requirements
qualifying_hiatus AS (
    SELECT
        (prev_last_round + 1)         AS first_missed_round,
        (next_first_round - 1)        AS last_missed_round
    FROM paired_stints
    WHERE missed_count BETWEEN 1 AND 2               -- missed fewer than three races
      AND prev_constructor_id <> next_constructor_id -- changed team
)

SELECT
    ROUND(AVG(first_missed_round), 4) AS avg_first_missed_round,
    ROUND(AVG(last_missed_round), 4)  AS avg_last_missed_round
FROM qualifying_hiatus;