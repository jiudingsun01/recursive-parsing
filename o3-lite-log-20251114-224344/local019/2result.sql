WITH nxt_belt_ids AS (
    SELECT id
    FROM Belts
    WHERE name LIKE '%NXT%'              -- keep only NXT championships
),
nxt_matches AS (
    SELECT
        m.*,
        -- convert duration string mm:ss (or m:ss) to total seconds
        (CAST(substr(m."duration", 1, instr(m."duration", ':')-1) AS INTEGER) * 60 +
         CAST(substr(m."duration", instr(m."duration", ':')+1) AS INTEGER)
        ) AS total_seconds
    FROM Matches AS m
    WHERE m."title_id" IN (SELECT id FROM nxt_belt_ids)  -- matches for an NXT title
      AND m."title_change" = 0                           -- exclude title changes
      AND m."duration" <> ''                             -- need a time value
)
SELECT
    w_win.name  AS winner_name,
    w_lose.name AS loser_name
FROM nxt_matches AS nm
JOIN Wrestlers AS w_win  ON w_win.id  = CAST(nm."winner_id" AS INTEGER)
JOIN Wrestlers AS w_lose ON w_lose.id = CAST(nm."loser_id"  AS INTEGER)
ORDER BY nm.total_seconds ASC
LIMIT 1;