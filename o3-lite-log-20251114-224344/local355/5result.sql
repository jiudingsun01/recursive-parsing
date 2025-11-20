WITH ordered AS (
    SELECT
        "year",
        "driver_id",
        "constructor_id",
        "first_round",
        "last_round",
        LEAD("first_round") OVER (
            PARTITION BY "year", "driver_id"
            ORDER BY "first_round"
        )                       AS next_first_round,
        LEAD("constructor_id") OVER (
            PARTITION BY "year", "driver_id"
            ORDER BY "first_round"
        )                       AS next_constructor_id
    FROM "drives"
),
hiatus AS (
    /* keep only the immediate gaps that meet all stated conditions */
    SELECT
        "year",
        "driver_id",
        "constructor_id"        AS pre_constructor_id,
        next_constructor_id     AS post_constructor_id,
        ("last_round" + 1)      AS first_missed_round,
        (next_first_round - 1)  AS last_missed_round,
        (next_first_round - "last_round" - 1) AS races_missed
    FROM ordered
    WHERE
        next_first_round IS NOT NULL                      -- there is a following stint
        AND (next_first_round - "last_round" - 1) BETWEEN 1 AND 2   -- missed < 3 races
        AND "constructor_id" <> next_constructor_id       -- switched teams
)
SELECT
    ROUND(AVG(first_missed_round), 4) AS average_first_round_missed,
    ROUND(AVG(last_missed_round), 4)  AS average_last_round_missed
FROM hiatus;