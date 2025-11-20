WITH winner_teams AS (
    /* Identify the winner (home or away) for every decided match */
    SELECT
        CASE
            WHEN "home_team_goal" > "away_team_goal" THEN "home_team_api_id"
            WHEN "away_team_goal" > "home_team_goal" THEN "away_team_api_id"
        END AS team_api_id
    FROM "Match"
    WHERE "home_team_goal" IS NOT NULL
      AND "away_team_goal" IS NOT NULL
      AND "home_team_goal" <> "away_team_goal"          -- exclude draws
),
win_counts AS (
    /* Count total wins for each team */
    SELECT
        team_api_id,
        COUNT(*) AS wins
    FROM winner_teams
    GROUP BY team_api_id
)
SELECT
    t."team_long_name"      AS team_name,
    wc.wins
FROM win_counts wc
JOIN "Team" t
  ON t."team_api_id" = wc.team_api_id
ORDER BY
    wc.wins DESC
LIMIT 10;