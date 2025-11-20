WITH ball_details AS (
    SELECT 
        b.bowler                                       AS player_id,
        COALESCE(bs.runs_scored, 0) +
        COALESCE(er.extra_runs, 0)                     AS runs_conceded_on_ball,
        CASE 
            WHEN wt.player_out IS NOT NULL 
                 AND (wt.kind_out IS NULL OR LOWER(wt.kind_out) <> 'run out')
            THEN 1 
            ELSE 0 
        END                                            AS wicket_on_ball
    FROM ball_by_ball b
    LEFT JOIN batsman_scored bs
           ON bs.match_id  = b.match_id
          AND bs.over_id   = b.over_id
          AND bs.ball_id   = b.ball_id
          AND bs.innings_no = b.innings_no
    LEFT JOIN extra_runs er
           ON er.match_id  = b.match_id
          AND er.over_id   = b.over_id
          AND er.ball_id   = b.ball_id
          AND er.innings_no = b.innings_no
    LEFT JOIN wicket_taken wt
           ON wt.match_id  = b.match_id
          AND wt.over_id   = b.over_id
          AND wt.ball_id   = b.ball_id
          AND wt.innings_no = b.innings_no
),
bowler_stats AS (
    SELECT
        player_id,
        SUM(runs_conceded_on_ball)            AS total_runs_conceded,
        SUM(wicket_on_ball)                   AS total_wickets
    FROM ball_details
    GROUP BY player_id
    HAVING total_wickets > 0                 -- consider only bowlers who have taken wickets
),
bowling_averages AS (
    SELECT
        p.player_name,
        CAST(total_runs_conceded AS REAL) / total_wickets AS bowling_average
    FROM bowler_stats bs
    JOIN player p ON p.player_id = bs.player_id
)
SELECT player_name
FROM bowling_averages
ORDER BY bowling_average ASC
LIMIT 1;