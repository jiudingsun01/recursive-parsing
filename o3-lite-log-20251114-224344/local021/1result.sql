WITH player_match_total AS (
    /* 1. Compute total runs scored by every striker in each match */
    SELECT 
        b.match_id,
        b.striker              AS player_id,
        SUM(bs.runs_scored)    AS total_runs
    FROM ball_by_ball AS b
    JOIN batsman_scored AS bs
          ON  b.match_id = bs.match_id
          AND b.over_id  = bs.over_id
          AND b.ball_id  = bs.ball_id
          AND b.innings_no = bs.innings_no
    GROUP BY b.match_id, b.striker
),
qualified_scores AS (
    /* 2. Keep only those player-match scores greater than 50 */
    SELECT total_runs
    FROM player_match_total
    WHERE total_runs > 50
)
/* 3. Average of those scores, rounded to 4 decimal places */
SELECT ROUND(AVG(total_runs), 4) AS average_total_runs
FROM qualified_scores;