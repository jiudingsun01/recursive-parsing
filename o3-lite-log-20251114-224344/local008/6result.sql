WITH batting_numeric AS (
    SELECT
        player_id,
        CAST(NULLIF(g ,'') AS INTEGER)  AS g,
        CAST(NULLIF(r ,'') AS INTEGER)  AS r,
        CAST(NULLIF(h ,'') AS INTEGER)  AS h,
        CAST(NULLIF(hr,'') AS INTEGER)  AS hr
    FROM batting
),
max_values AS (
    SELECT 'games_played' AS metric , MAX(g)  AS max_val FROM batting_numeric UNION ALL
    SELECT 'runs'         AS metric , MAX(r)  AS max_val FROM batting_numeric UNION ALL
    SELECT 'hits'         AS metric , MAX(h)  AS max_val FROM batting_numeric UNION ALL
    SELECT 'home_runs'    AS metric , MAX(hr) AS max_val FROM batting_numeric
),
players_with_max AS (
    SELECT bn.player_id , 'games_played' AS metric , bn.g  AS value
    FROM batting_numeric bn
    JOIN max_values mv ON mv.metric='games_played' AND bn.g  = mv.max_val

    UNION ALL
    SELECT bn.player_id , 'runs'         AS metric , bn.r  AS value
    FROM batting_numeric bn
    JOIN max_values mv ON mv.metric='runs'        AND bn.r  = mv.max_val

    UNION ALL
    SELECT bn.player_id , 'hits'         AS metric , bn.h  AS value
    FROM batting_numeric bn
    JOIN max_values mv ON mv.metric='hits'        AND bn.h  = mv.max_val

    UNION ALL
    SELECT bn.player_id , 'home_runs'    AS metric , bn.hr AS value
    FROM batting_numeric bn
    JOIN max_values mv ON mv.metric='home_runs'   AND bn.hr = mv.max_val
)
SELECT
    p.name_given,
    pw.metric,
    pw.value
FROM players_with_max pw
JOIN player p ON p.player_id = pw.player_id
ORDER BY pw.metric, p.name_given;