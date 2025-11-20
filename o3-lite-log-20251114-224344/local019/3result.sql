WITH nxt_belts AS (
    SELECT id
    FROM Belts
    WHERE name LIKE '%NXT%'
),
nxt_matches AS (
    SELECT  m.id,
            CAST(m.winner_id AS INTEGER) AS winner_id,
            CAST(m.loser_id  AS INTEGER) AS loser_id,
            CASE
                WHEN m.duration LIKE '__:__'      -- mm:ss
                THEN (CAST(substr(m.duration,1,2) AS INTEGER) * 60 +
                      CAST(substr(m.duration,4,2) AS INTEGER))
                WHEN m.duration LIKE '__:__:__'   -- hh:mm:ss
                THEN (CAST(substr(m.duration,1,2) AS INTEGER) * 3600 +
                      CAST(substr(m.duration,4,2) AS INTEGER) * 60 +
                      CAST(substr(m.duration,7,2) AS INTEGER))
            END AS seconds
    FROM Matches m
    WHERE m.title_id IN (SELECT id FROM nxt_belts)
      AND m.title_change = 0               -- exclude title-change matches
      AND m.duration <> ''                 -- ensure duration is known
),
shortest_match AS (
    SELECT id, winner_id, loser_id
    FROM nxt_matches
    WHERE seconds = (SELECT MIN(seconds) FROM nxt_matches)
)
SELECT w1.name AS wrestler_one,
       w2.name AS wrestler_two
FROM shortest_match sm
JOIN Wrestlers w1 ON w1.id = sm.winner_id
JOIN Wrestlers w2 ON w2.id = sm.loser_id;