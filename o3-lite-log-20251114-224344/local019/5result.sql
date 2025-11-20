SELECT
  w1.name AS winner_name,
  w2.name AS loser_name
FROM Matches m
JOIN Belts b
  ON m.title_id = b.id
JOIN Wrestlers w1
  ON CAST(m.winner_id AS INTEGER) = w1.id
JOIN Wrestlers w2
  ON CAST(m.loser_id AS INTEGER) = w2.id
WHERE b.name LIKE '%NXT%'          -- only NXT-related titles
  AND m.title_change = 0           -- exclude matches with a title change
  AND m.duration <> ''             -- make sure a duration is recorded
ORDER BY
  CASE                                 -- convert duration to total seconds
    WHEN length(m.duration) = 5  THEN
         (substr(m.duration,1,2)*60 + substr(m.duration,4,2))        --  MM:SS
    WHEN length(m.duration) = 8  THEN
         (substr(m.duration,1,2)*3600 + substr(m.duration,4,2)*60 +
          substr(m.duration,7,2))                                    -- HH:MM:SS
    ELSE 999999
  END ASC                         -- shortest match first
LIMIT 1;