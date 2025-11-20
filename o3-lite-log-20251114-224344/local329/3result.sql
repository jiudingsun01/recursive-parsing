WITH input AS (
    SELECT
        "session",
        MIN("stamp") AS input_time
    FROM "form_log"
    WHERE "path" = '/regist/input'
    GROUP BY "session"
),
confirm AS (
    SELECT
        "session",
        MIN("stamp") AS confirm_time
    FROM "form_log"
    WHERE "path" = '/regist/confirm'
    GROUP BY "session"
),
valid_sessions AS (
    SELECT
        i."session"
    FROM input i
    JOIN confirm c
      ON i."session" = c."session"
    WHERE i.input_time < c.confirm_time      -- input happened before confirm
)
SELECT COUNT(DISTINCT "session") AS unique_session_count
FROM valid_sessions;