WITH input_log AS (
    SELECT
        "session",
        MIN("stamp") AS first_input_time
    FROM "form_log"
    WHERE "path" = '/regist/input'
    GROUP BY "session"
),
confirm_log AS (
    SELECT
        "session",
        MIN("stamp") AS first_confirm_time
    FROM "form_log"
    WHERE "path" = '/regist/confirm'
    GROUP BY "session"
),
qualified_sessions AS (
    SELECT
        i."session"
    FROM input_log i
    JOIN confirm_log c
      ON i."session" = c."session"
    WHERE i.first_input_time < c.first_confirm_time   -- ensures correct order
)
SELECT COUNT(*) AS unique_session_count
FROM qualified_sessions;