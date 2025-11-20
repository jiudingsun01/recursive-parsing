WITH relevant AS (
    SELECT
        m.id,
        CAST(m.winner_id AS INTEGER) AS winner_id,
        CAST(m.loser_id  AS INTEGER) AS loser_id,
        m.duration,
        CASE
            /* format hh:mm:ss */
            WHEN m."duration" LIKE '%:%:%' THEN
                  (CAST(substr(m."duration",1,instr(m."duration",':')-1) AS INTEGER) * 3600)
                + (CAST(substr(
                          m."duration",
                          instr(m."duration",':')+1,
                          instr(substr(m."duration", instr(m."duration",':')+1), ':')-1
                     ) AS INTEGER) * 60)
                + CAST(substr(m."duration",length(m."duration")-1,2) AS INTEGER)

            /* format mm:ss */
            WHEN m."duration" LIKE '%:%' THEN
                  (CAST(substr(m."duration",1,instr(m."duration",':')-1) AS INTEGER) * 60)
                + CAST(substr(m."duration", instr(m."duration",':')+1) AS INTEGER)
            ELSE NULL
        END AS seconds
    FROM "Matches" AS m
    JOIN "Belts"   AS b ON m."title_id" = b."id"
    WHERE b."name" LIKE '%NXT%'
      AND (m."title_change" IS NULL OR m."title_change" = 0)
      AND m."duration" IS NOT NULL
      AND m."duration" <> ''
),
min_match AS (
    SELECT *
    FROM relevant
    WHERE seconds IS NOT NULL
    ORDER BY seconds
    LIMIT 1
)
SELECT
    w1."name" AS wrestler_1,
    w2."name" AS wrestler_2
FROM min_match AS mm
JOIN "Wrestlers" AS w1 ON w1."id" = mm.winner_id
JOIN "Wrestlers" AS w2 ON w2."id" = mm.loser_id;