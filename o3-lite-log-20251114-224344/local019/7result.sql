WITH duration_parsed AS (
    SELECT
        m.id AS match_id,
        CAST(m.winner_id AS INTEGER) AS winner_id,
        CAST(m.loser_id AS INTEGER)  AS loser_id,
        /* convert the duration to total seconds                 */
        /* handles both HH:MM:SS and MM:SS formats               */
        CASE
            WHEN m.duration LIKE '%:%:%' THEN
                  /* HH:MM:SS */
                  (  CAST(substr(m.duration,1,instr(m.duration,':')-1) AS INTEGER) * 3600
                   +CAST(substr(m.duration,
                                 instr(m.duration,':')+1,
                                 instr(substr(m.duration,instr(m.duration,':')+1),':')-1
                                ) AS INTEGER) * 60
                   +CAST(substr(m.duration,length(m.duration)-1,2) AS INTEGER)
                  )
            ELSE
                  /* MM:SS */
                  (  CAST(substr(m.duration,1,instr(m.duration,':')-1) AS INTEGER) * 60
                   +CAST(substr(m.duration,instr(m.duration,':')+1) AS INTEGER)
                  )
        END AS total_secs
    FROM Matches AS m
    JOIN Belts   AS b ON b.id = m.title_id
    WHERE b.name LIKE '%NXT%'          -- only NXT titles
      AND m.title_change = 0           -- exclude title changes
      AND m.duration IS NOT NULL
      AND m.duration <> ''
), shortest_match AS (
    SELECT *
    FROM duration_parsed
    WHERE total_secs IS NOT NULL
    ORDER BY total_secs ASC
    LIMIT 1
)
SELECT
    w1.name AS winner_name,
    w2.name AS loser_name
FROM shortest_match AS sm
JOIN Wrestlers AS w1 ON w1.id = sm.winner_id
JOIN Wrestlers AS w2 ON w2.id = sm.loser_id;