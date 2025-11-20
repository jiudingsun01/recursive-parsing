WITH input AS (
    SELECT
        session,
        MIN(stamp) AS input_stamp
    FROM form_log
    WHERE path = '/regist/input'
    GROUP BY session
),
confirm AS (
    SELECT
        session,
        MIN(stamp) AS confirm_stamp
    FROM form_log
    WHERE path = '/regist/confirm'
    GROUP BY session
)
SELECT COUNT(*) AS unique_session_count
FROM input
JOIN confirm USING (session)
WHERE input_stamp < confirm_stamp;