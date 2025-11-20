WITH match_winners AS (
    /* Identify the winner (if any) of every match */
    SELECT
        "league_id",
        CASE
            WHEN "home_team_goal" > "away_team_goal" THEN "home_team_api_id"
            WHEN "away_team_goal" > "home_team_goal" THEN "away_team_api_id"
            ELSE NULL
        END AS winner_team_api_id
    FROM "Match"
),
wins AS (
    /* Count wins per team inside each league */
    SELECT
        "league_id",
        winner_team_api_id AS team_api_id,
        COUNT(*) AS wins
    FROM match_winners
    WHERE winner_team_api_id IS NOT NULL
    GROUP BY "league_id", winner_team_api_id
),
league_teams AS (
    /* Every team that ever appeared (home or away) in each league */
    SELECT DISTINCT "league_id", "home_team_api_id" AS team_api_id
    FROM "Match"
    UNION
    SELECT DISTINCT "league_id", "away_team_api_id"
    FROM "Match"
),
wins_full AS (
    /* Attach win counts to all teams, defaulting missing values to 0 */
    SELECT
        lt."league_id",
        lt."team_api_id",
        COALESCE(w.wins, 0) AS wins
    FROM league_teams lt
    LEFT JOIN wins w
      ON lt."league_id" = w."league_id"
     AND lt."team_api_id" = w."team_api_id"
),
min_team_per_league AS (
    /* For each league, keep the single team (lowest id) with the fewest wins */
    SELECT
        wf."league_id",
        MIN(wf."team_api_id") AS team_api_id          -- tie-breaker
    FROM wins_full wf
    JOIN (
        SELECT "league_id", MIN(wins) AS min_wins
        FROM wins_full
        GROUP BY "league_id"
    ) mw
      ON wf."league_id" = mw."league_id"
     AND wf.wins          = mw.min_wins
    GROUP BY wf."league_id"
)
SELECT
    c."name"         AS country_name,
    l."name"         AS league_name,
    t."team_long_name" AS team_name,
    wf.wins          AS total_wins
FROM min_team_per_league m
JOIN wins_full  wf ON  wf."league_id" = m."league_id"
                  AND wf.team_api_id  = m.team_api_id
JOIN "League"   l  ON l.id            = wf."league_id"
JOIN "Country"  c  ON c.id            = l.country_id
JOIN "Team"     t  ON t.team_api_id   = wf.team_api_id
ORDER BY l.id;