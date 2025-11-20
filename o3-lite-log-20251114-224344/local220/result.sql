WITH outcomes AS (

    /* -------- home team players -------- */
    SELECT "home_player_1"  AS player_id,
           CASE WHEN "home_team_goal" > "away_team_goal" THEN 'win' ELSE 'loss' END AS result
    FROM   Match
    WHERE  "home_player_1" IS NOT NULL
      AND  "home_team_goal" <> "away_team_goal"
    UNION ALL
    SELECT "home_player_2", CASE WHEN "home_team_goal" > "away_team_goal" THEN 'win' ELSE 'loss' END
    FROM   Match
    WHERE  "home_player_2" IS NOT NULL
      AND  "home_team_goal" <> "away_team_goal"
    UNION ALL
    SELECT "home_player_3", CASE WHEN "home_team_goal" > "away_team_goal" THEN 'win' ELSE 'loss' END
    FROM   Match
    WHERE  "home_player_3" IS NOT NULL
      AND  "home_team_goal" <> "away_team_goal"
    UNION ALL
    SELECT "home_player_4", CASE WHEN "home_team_goal" > "away_team_goal" THEN 'win' ELSE 'loss' END
    FROM   Match
    WHERE  "home_player_4" IS NOT NULL
      AND  "home_team_goal" <> "away_team_goal"
    UNION ALL
    SELECT "home_player_5", CASE WHEN "home_team_goal" > "away_team_goal" THEN 'win' ELSE 'loss' END
    FROM   Match
    WHERE  "home_player_5" IS NOT NULL
      AND  "home_team_goal" <> "away_team_goal"
    UNION ALL
    SELECT "home_player_6", CASE WHEN "home_team_goal" > "away_team_goal" THEN 'win' ELSE 'loss' END
    FROM   Match
    WHERE  "home_player_6" IS NOT NULL
      AND  "home_team_goal" <> "away_team_goal"
    UNION ALL
    SELECT "home_player_7", CASE WHEN "home_team_goal" > "away_team_goal" THEN 'win' ELSE 'loss' END
    FROM   Match
    WHERE  "home_player_7" IS NOT NULL
      AND  "home_team_goal" <> "away_team_goal"
    UNION ALL
    SELECT "home_player_8", CASE WHEN "home_team_goal" > "away_team_goal" THEN 'win' ELSE 'loss' END
    FROM   Match
    WHERE  "home_player_8" IS NOT NULL
      AND  "home_team_goal" <> "away_team_goal"
    UNION ALL
    SELECT "home_player_9", CASE WHEN "home_team_goal" > "away_team_goal" THEN 'win' ELSE 'loss' END
    FROM   Match
    WHERE  "home_player_9" IS NOT NULL
      AND  "home_team_goal" <> "away_team_goal"
    UNION ALL
    SELECT "home_player_10", CASE WHEN "home_team_goal" > "away_team_goal" THEN 'win' ELSE 'loss' END
    FROM   Match
    WHERE  "home_player_10" IS NOT NULL
      AND  "home_team_goal" <> "away_team_goal"
    UNION ALL
    SELECT "home_player_11", CASE WHEN "home_team_goal" > "away_team_goal" THEN 'win' ELSE 'loss' END
    FROM   Match
    WHERE  "home_player_11" IS NOT NULL
      AND  "home_team_goal" <> "away_team_goal"

    /* -------- away team players -------- */
    UNION ALL
    SELECT "away_player_1", CASE WHEN "home_team_goal" < "away_team_goal" THEN 'win' ELSE 'loss' END
    FROM   Match
    WHERE  "away_player_1" IS NOT NULL
      AND  "home_team_goal" <> "away_team_goal"
    UNION ALL
    SELECT "away_player_2", CASE WHEN "home_team_goal" < "away_team_goal" THEN 'win' ELSE 'loss' END
    FROM   Match
    WHERE  "away_player_2" IS NOT NULL
      AND  "home_team_goal" <> "away_team_goal"
    UNION ALL
    SELECT "away_player_3", CASE WHEN "home_team_goal" < "away_team_goal" THEN 'win' ELSE 'loss' END
    FROM   Match
    WHERE  "away_player_3" IS NOT NULL
      AND  "home_team_goal" <> "away_team_goal"
    UNION ALL
    SELECT "away_player_4", CASE WHEN "home_team_goal" < "away_team_goal" THEN 'win' ELSE 'loss' END
    FROM   Match
    WHERE  "away_player_4" IS NOT NULL
      AND  "home_team_goal" <> "away_team_goal"
    UNION ALL
    SELECT "away_player_5", CASE WHEN "home_team_goal" < "away_team_goal" THEN 'win' ELSE 'loss' END
    FROM   Match
    WHERE  "away_player_5" IS NOT NULL
      AND  "home_team_goal" <> "away_team_goal"
    UNION ALL
    SELECT "away_player_6", CASE WHEN "home_team_goal" < "away_team_goal" THEN 'win' ELSE 'loss' END
    FROM   Match
    WHERE  "away_player_6" IS NOT NULL
      AND  "home_team_goal" <> "away_team_goal"
    UNION ALL
    SELECT "away_player_7", CASE WHEN "home_team_goal" < "away_team_goal" THEN 'win' ELSE 'loss' END
    FROM   Match
    WHERE  "away_player_7" IS NOT NULL
      AND  "home_team_goal" <> "away_team_goal"
    UNION ALL
    SELECT "away_player_8", CASE WHEN "home_team_goal" < "away_team_goal" THEN 'win' ELSE 'loss' END
    FROM   Match
    WHERE  "away_player_8" IS NOT NULL
      AND  "home_team_goal" <> "away_team_goal"
    UNION ALL
    SELECT "away_player_9", CASE WHEN "home_team_goal" < "away_team_goal" THEN 'win' ELSE 'loss' END
    FROM   Match
    WHERE  "away_player_9" IS NOT NULL
      AND  "home_team_goal" <> "away_team_goal"
    UNION ALL
    SELECT "away_player_10", CASE WHEN "home_team_goal" < "away_team_goal" THEN 'win' ELSE 'loss' END
    FROM   Match
    WHERE  "away_player_10" IS NOT NULL
      AND  "home_team_goal" <> "away_team_goal"
    UNION ALL
    SELECT "away_player_11", CASE WHEN "home_team_goal" < "away_team_goal" THEN 'win' ELSE 'loss' END
    FROM   Match
    WHERE  "away_player_11" IS NOT NULL
      AND  "home_team_goal" <> "away_team_goal"
),

player_totals AS (
    SELECT player_id,
           SUM( result = 'win' )  AS wins,
           SUM( result = 'loss' ) AS losses
    FROM   outcomes
    GROUP  BY player_id
),

most_wins AS (
    SELECT player_id, wins
    FROM   player_totals
    ORDER  BY wins DESC
    LIMIT  1
),

most_losses AS (
    SELECT player_id, losses
    FROM   player_totals
    ORDER  BY losses DESC
    LIMIT  1
)

SELECT 'most_wins'  AS category,
       p.player_name,
       mw.wins      AS matches
FROM   most_wins mw
JOIN   Player p
       ON p.player_api_id = mw.player_id

UNION ALL

SELECT 'most_losses',
       p.player_name,
       ml.losses
FROM   most_losses ml
JOIN   Player p
       ON p.player_api_id = ml.player_id;