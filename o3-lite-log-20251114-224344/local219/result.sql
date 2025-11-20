WITH all_teams AS (
    /* every team that has ever appeared in a match of a given league */
    SELECT league_id,
           home_team_api_id  AS team_api_id
    FROM   Match
    UNION
    SELECT league_id,
           away_team_api_id
    FROM   Match
),
team_wins AS (
    /* total wins (home-wins + away-wins) for every team in every league */
    SELECT 
        at.league_id,
        at.team_api_id,
        SUM(
              CASE 
                   WHEN m.home_team_api_id = at.team_api_id 
                        AND m.home_team_goal  > m.away_team_goal THEN 1
                   WHEN m.away_team_api_id = at.team_api_id 
                        AND m.away_team_goal  > m.home_team_goal THEN 1
                   ELSE 0
              END
        ) AS wins
    FROM   all_teams at
    LEFT JOIN Match m
           ON m.league_id = at.league_id
          AND (m.home_team_api_id = at.team_api_id 
               OR m.away_team_api_id = at.team_api_id)
    GROUP BY at.league_id, at.team_api_id
),
fewest_per_league AS (
    /* find the minimum wins within every league */
    SELECT 
        league_id,
        MIN(wins) AS min_wins
    FROM   team_wins
    GROUP BY league_id
),
ranked AS (
    /* keep only one (the first by lowest team_api_id) team per league with min wins */
    SELECT 
        tw.league_id,
        tw.team_api_id,
        tw.wins,
        ROW_NUMBER() OVER (PARTITION BY tw.league_id ORDER BY tw.wins, tw.team_api_id) AS rn
    FROM   team_wins  tw
    JOIN   fewest_per_league f
           ON tw.league_id = f.league_id
          AND tw.wins = f.min_wins
)
SELECT 
    l.name         AS league_name,
    t.team_long_name AS team_name,
    ranked.wins    AS total_wins
FROM   ranked
JOIN   League l ON l.id = ranked.league_id
JOIN   Team   t ON t.team_api_id = ranked.team_api_id
WHERE  ranked.rn = 1
ORDER  BY l.name;