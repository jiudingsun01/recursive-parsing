WITH runs_per_bowler AS (
    SELECT 
        b.bowler        AS player_id,
        SUM(s.runs_scored + COALESCE(e.extra_runs,0)) AS runs_conceded
    FROM ball_by_ball AS b
    JOIN batsman_scored AS s
          ON  b.match_id   = s.match_id
          AND b.over_id    = s.over_id
          AND b.ball_id    = s.ball_id
          AND b.innings_no = s.innings_no
    LEFT JOIN extra_runs  AS e
          ON  b.match_id   = e.match_id
          AND b.over_id    = e.over_id
          AND b.ball_id    = e.ball_id
          AND b.innings_no = e.innings_no
    GROUP BY b.bowler
),
wickets_per_bowler AS (
    SELECT 
        b.bowler        AS player_id,
        COUNT(*)        AS wickets
    FROM ball_by_ball AS b
    JOIN wicket_taken AS w
          ON  b.match_id   = w.match_id
          AND b.over_id    = w.over_id
          AND b.ball_id    = w.ball_id
          AND b.innings_no = w.innings_no
    GROUP BY b.bowler
),
bowling_avg AS (
    SELECT
        r.player_id,
        (r.runs_conceded * 1.0) / w.wickets AS bowling_avg
    FROM runs_per_bowler    AS r
    JOIN wickets_per_bowler AS w
          ON r.player_id = w.player_id
    WHERE w.wickets > 0
)
SELECT 
    p.player_name,
    ROUND(b.bowling_avg, 4) AS bowling_average
FROM bowling_avg AS b
JOIN player AS p
      ON p.player_id = b.player_id
ORDER BY b.bowling_avg ASC
LIMIT 1;