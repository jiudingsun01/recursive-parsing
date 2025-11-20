WITH nxt_belts AS (
    SELECT id
    FROM Belts
    WHERE name LIKE '%NXT%'                      -- any NXT-related championship
),
nxt_matches AS (
    SELECT
        m.id,
        m.winner_id,
        m.loser_id,
        CASE
            WHEN m.duration IS NULL OR m.duration = '' THEN NULL
            /* two colons → H:MM:SS or HH:MM:SS */
            WHEN (LENGTH(m.duration) - LENGTH(REPLACE(m.duration, ':', ''))) = 2 THEN
                     (CAST(substr(m.duration, 1, instr(m.duration, ':') - 1) AS INTEGER) * 3600) +
                     (CAST(substr(m.duration, instr(m.duration, ':') + 1, 2) AS INTEGER) * 60) +
                     (CAST(substr(m.duration, LENGTH(m.duration) - 1, 2) AS INTEGER))
            /* one colon → M:SS or MM:SS */
            WHEN (LENGTH(m.duration) - LENGTH(REPLACE(m.duration, ':', ''))) = 1 THEN
                     (CAST(substr(m.duration, 1, instr(m.duration, ':') - 1) AS INTEGER) * 60) +
                     (CAST(substr(m.duration, instr(m.duration, ':') + 1) AS INTEGER))
        END AS total_seconds
    FROM Matches m
    WHERE m.title_id IN (SELECT id FROM nxt_belts)
      AND m.title_change = 0                     -- exclude title changes
      AND m.duration NOT NULL
      AND m.duration <> ''
)
SELECT
    w1.name AS wrestler_1,
    w2.name AS wrestler_2
FROM nxt_matches nm
JOIN Wrestlers w1 ON w1.id = CAST(nm.winner_id AS INTEGER)
JOIN Wrestlers w2 ON w2.id = CAST(nm.loser_id AS INTEGER)
WHERE nm.total_seconds IS NOT NULL
ORDER BY nm.total_seconds
LIMIT 1;