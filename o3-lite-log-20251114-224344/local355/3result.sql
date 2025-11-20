WITH ordered AS (
    SELECT
        "year",
        "driver_id",
        "constructor_id",
        "first_round",
        "last_round",
        LEAD("first_round") OVER (PARTITION BY "year", "driver_id" ORDER BY "first_round")   AS next_first_round,
        LEAD("constructor_id") OVER (PARTITION BY "year", "driver_id" ORDER BY "first_round") AS next_constructor_id
    FROM "drives"
),
gaps AS (
    SELECT
        "year",
        "driver_id",
        ("last_round" + 1)               AS gap_first_round,
        ("next_first_round" - 1)         AS gap_last_round,
        ("next_first_round" - "last_round" - 1) AS gap_length
    FROM ordered
    WHERE "next_first_round" IS NOT NULL
      AND ("next_first_round" - "last_round" - 1) > 0          -- at least one race missed
      AND ("next_first_round" - "last_round" - 1) < 3          -- fewer than three races missed
      AND "constructor_id" <> "next_constructor_id"            -- switched teams across the gap
)
SELECT
    ROUND(AVG(gap_first_round), 4) AS avg_first_round_missed,
    ROUND(AVG(gap_last_round), 4)  AS avg_last_round_missed
FROM gaps;