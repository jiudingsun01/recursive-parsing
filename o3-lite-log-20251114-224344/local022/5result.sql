WITH player_runs AS (
    /* total runs scored by every batsman in every match */
    SELECT 
        b.match_id,
        b.striker            AS player_id,
        SUM(bs.runs_scored)  AS total_runs
    FROM batsman_scored AS bs
    JOIN ball_by_ball AS b
      ON b.match_id   = bs.match_id
     AND b.over_id    = bs.over_id
     AND b.ball_id    = bs.ball_id
     AND b.innings_no = bs.innings_no
    GROUP BY b.match_id, b.striker
),
centurions AS (
    /* players who made at least 100 in a match */
    SELECT *
    FROM player_runs
    WHERE total_runs >= 100
),
centurion_teams AS (
    /* identify the team each centurion represented in that match */
    SELECT 
        c.match_id,
        c.player_id,
        c.total_runs,
        pm.team_id
    FROM centurions AS c
    JOIN player_match AS pm
      ON pm.match_id  = c.match_id
     AND pm.player_id = c.player_id
),
losing_centurions AS (
    /* keep only those whose team lost the match */
    SELECT ct.*
    FROM centurion_teams AS ct
    JOIN match AS m
      ON m.match_id = ct.match_id
    WHERE m.match_winner IS NOT NULL         -- ignore ties / no-results
      AND ct.team_id <> m.match_winner       -- player’s team did not win
)
SELECT DISTINCT p.player_name
FROM losing_centurions AS lc
JOIN player AS p
  ON p.player_id = lc.player_id;