WITH nxt_matches AS (
    SELECT
        m.id,
        m.winner_id,
        m.loser_id,
        m.duration,
        /* turn the duration string into seconds so we can look
           for the shortest one                                   */
        CASE
            /* format HH:MM:SS  (two colons) */
            WHEN (LENGTH(m.duration) - LENGTH(REPLACE(m.duration,':',''))) = 2
                 THEN CAST( strftime('%s','1970-01-01 ' || m.duration)
                          - strftime('%s','1970-01-01 00:00:00') AS INTEGER)
            /* format  MM:SS   (one colon)   */
            WHEN (LENGTH(m.duration) - LENGTH(REPLACE(m.duration,':',''))) = 1
                 THEN CAST( strftime('%s','1970-01-01 00:' || m.duration)
                          - strftime('%s','1970-01-01 00:00:00') AS INTEGER)
            ELSE NULL
        END AS seconds
    FROM Matches  m
    JOIN Belts    b  ON b.id = m.title_id
    WHERE b.name LIKE '%NXT%'          -- limit to NXT-related titles
      AND (m.title_change IS NULL OR m.title_change = 0)   -- exclude title changes
      AND m.duration <> ''                                  -- ignore missing times
),
shortest AS (
    SELECT *
    FROM   nxt_matches
    WHERE  seconds IS NOT NULL
    ORDER BY seconds ASC
    LIMIT 1
)
SELECT
       w1.name AS wrestler_one,
       w2.name AS wrestler_two
FROM   shortest  s
JOIN   Wrestlers w1 ON w1.id = s.winner_id
JOIN   Wrestlers w2 ON w2.id = s.loser_id;