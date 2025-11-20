WITH nxt_matches AS (
    SELECT 
        m.id,
        m.winner_id,
        m.loser_id,
        60*CAST(substr(m.duration,1, instr(m.duration,':')-1) AS INTEGER) +
        CAST(substr(m.duration, instr(m.duration,':')+1) AS INTEGER)     AS seconds
    FROM Matches  m
    JOIN Belts    b ON b.id = m.title_id
    WHERE b.name LIKE '%NXT%'                -- only NXT titles
      AND COALESCE(m.title_change,0) = 0     -- exclude title-change bouts
      AND m.duration IS NOT NULL
      AND m.duration <> ''                   -- be sure duration exists
),
shortest_match AS (
    SELECT *
    FROM   nxt_matches
    ORDER BY seconds
    LIMIT 1
)
SELECT 
    w1.name AS winner_name,
    w2.name AS loser_name
FROM   shortest_match sm
JOIN   Wrestlers w1 ON w1.id = CAST(sm.winner_id AS INTEGER)
JOIN   Wrestlers w2 ON w2.id = CAST(sm.loser_id AS INTEGER);