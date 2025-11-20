WITH max_per_interest AS (
    /* pick the month where each interest_id reached its highest composition
       (if multiple months share that max, take the earliest) */
    SELECT
        im."interest_id",
        im."month_year",
        im."composition",
        m."interest_name",
        ROW_NUMBER() OVER (
            PARTITION BY im."interest_id"
            ORDER BY im."composition" DESC,
                     im."_year",
                     im."_month"
        ) AS rn
    FROM "interest_metrics" AS im
    JOIN "interest_map" AS m
          ON m."id" = im."interest_id"
),
interest_best AS (
    SELECT
        "interest_id",
        "interest_name",
        "month_year",
        "composition"
    FROM   max_per_interest
    WHERE  rn = 1
),
top10 AS (            -- 10 highest composition values
    SELECT
        0               AS sort_order,      -- helper for final ordering
        "month_year",
        "interest_name",
        ROUND("composition", 4) AS composition
    FROM   interest_best
    ORDER BY "composition" DESC, "interest_name"
    LIMIT 10
),
bottom10 AS (         -- 10 lowest composition values
    SELECT
        1               AS sort_order,      -- helper for final ordering
        "month_year",
        "interest_name",
        ROUND("composition", 4) AS composition
    FROM   interest_best
    ORDER BY "composition" ASC, "interest_name"
    LIMIT 10
)
SELECT
    "month_year"      AS time,
    "interest_name",
    composition
FROM (
    SELECT * FROM top10
    UNION ALL
    SELECT * FROM bottom10
)
ORDER BY
    sort_order,                                   -- Top (0) first, Bottom (1) next
    CASE WHEN sort_order = 0 THEN composition * -1    -- within Top: highest first
         ELSE composition                            -- within Bottom: lowest first
    END,
    "interest_name";