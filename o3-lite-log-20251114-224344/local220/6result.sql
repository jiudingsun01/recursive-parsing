WITH match_outcome AS (
    SELECT
        id                                           AS match_id,
        CASE
            WHEN home_team_goal > away_team_goal THEN 'home_win'
            WHEN home_team_goal < away_team_goal THEN 'away_win'
            ELSE 'draw'
        END                                          AS outcome,
        home_player_1, home_player_2, home_player_3, home_player_4,
        home_player_5, home_player_6, home_player_7, home_player_8,
        home_player_9, home_player_10, home_player_11,
        away_player_1, away_player_2, away_player_3, away_player_4,
        away_player_5, away_player_6, away_player_7, away_player_8,
        away_player_9, away_player_10, away_player_11
    FROM "Match"
),
players_result AS (
    /* ------------  home side  ------------ */
    SELECT player_id,
           CASE WHEN outcome = 'home_win' THEN 'win'
                WHEN outcome = 'away_win' THEN 'loss' END AS result
    FROM (
          SELECT match_id, outcome, home_player_1  AS player_id FROM match_outcome UNION ALL
          SELECT match_id, outcome, home_player_2  FROM match_outcome UNION ALL
          SELECT match_id, outcome, home_player_3  FROM match_outcome UNION ALL
          SELECT match_id, outcome, home_player_4  FROM match_outcome UNION ALL
          SELECT match_id, outcome, home_player_5  FROM match_outcome UNION ALL
          SELECT match_id, outcome, home_player_6  FROM match_outcome UNION ALL
          SELECT match_id, outcome, home_player_7  FROM match_outcome UNION ALL
          SELECT match_id, outcome, home_player_8  FROM match_outcome UNION ALL
          SELECT match_id, outcome, home_player_9  FROM match_outcome UNION ALL
          SELECT match_id, outcome, home_player_10 FROM match_outcome UNION ALL
          SELECT match_id, outcome, home_player_11 FROM match_outcome
    )
    WHERE player_id IS NOT NULL

    UNION ALL

    /* ------------  away side  ------------ */
    SELECT player_id,
           CASE WHEN outcome = 'away_win' THEN 'win'
                WHEN outcome = 'home_win' THEN 'loss' END AS result
    FROM (
          SELECT match_id, outcome, away_player_1  AS player_id FROM match_outcome UNION ALL
          SELECT match_id, outcome, away_player_2  FROM match_outcome UNION ALL
          SELECT match_id, outcome, away_player_3  FROM match_outcome UNION ALL
          SELECT match_id, outcome, away_player_4  FROM match_outcome UNION ALL
          SELECT match_id, outcome, away_player_5  FROM match_outcome UNION ALL
          SELECT match_id, outcome, away_player_6  FROM match_outcome UNION ALL
          SELECT match_id, outcome, away_player_7  FROM match_outcome UNION ALL
          SELECT match_id, outcome, away_player_8  FROM match_outcome UNION ALL
          SELECT match_id, outcome, away_player_9  FROM match_outcome UNION ALL
          SELECT match_id, outcome, away_player_10 FROM match_outcome UNION ALL
          SELECT match_id, outcome, away_player_11 FROM match_outcome
    )
    WHERE player_id IS NOT NULL
),
filtered AS (
    /* drop draws */
    SELECT player_id, result
    FROM players_result
    WHERE result IS NOT NULL
),
counts AS (
    SELECT player_id,
           result,
           COUNT(*) AS matches_played
    FROM filtered
    GROUP BY player_id, result
),
max_counts AS (
    SELECT result,
           MAX(matches_played) AS max_matches
    FROM counts
    GROUP BY result
),
top_players AS (
    SELECT c.result,
           c.player_id,
           c.matches_played
    FROM counts c
    JOIN max_counts m
      ON c.result = m.result
     AND c.matches_played = m.max_matches
)
SELECT tp.result           AS outcome,          -- 'win' or 'loss'
       p.player_name       AS player,
       tp.matches_played   AS matches_count
FROM   top_players tp
JOIN   Player p
  ON   p.player_api_id = tp.player_id
ORDER BY outcome;