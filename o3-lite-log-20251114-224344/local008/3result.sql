WITH stat_leaders AS (
    /* Games Played */
    SELECT 
        player_id,
        g AS value,
        'Games Played' AS stat
    FROM batting
    WHERE g = (SELECT MAX(g) FROM batting)

    UNION ALL

    /* Runs */
    SELECT 
        player_id,
        r AS value,
        'Runs' AS stat
    FROM batting
    WHERE r = (SELECT MAX(r) FROM batting)

    UNION ALL

    /* Hits */
    SELECT 
        player_id,
        h AS value,
        'Hits' AS stat
    FROM batting
    WHERE h = (SELECT MAX(h) FROM batting)

    UNION ALL

    /* Home Runs */
    SELECT 
        player_id,
        hr AS value,
        'Home Runs' AS stat
    FROM batting
    WHERE hr = (SELECT MAX(hr) FROM batting)
)

SELECT 
    p.name_given,
    s.stat,
    s.value
FROM stat_leaders s
JOIN player p ON p.player_id = s.player_id
ORDER BY s.stat, p.name_given;