WITH max_values AS (
    SELECT 'games_played' AS stat, MAX(g)  AS value FROM batting
    UNION ALL
    SELECT 'runs',          MAX(r)        FROM batting
    UNION ALL
    SELECT 'hits',          MAX(h)        FROM batting
    UNION ALL
    SELECT 'home_runs',     MAX(hr)       FROM batting
),
players_with_max AS (
    SELECT mv.stat,
           mv.value,
           b.player_id
    FROM max_values mv
    JOIN batting b
         ON  (mv.stat = 'games_played' AND b.g  = mv.value)
         OR  (mv.stat = 'runs'         AND b.r  = mv.value)
         OR  (mv.stat = 'hits'         AND b.h  = mv.value)
         OR  (mv.stat = 'home_runs'    AND b.hr = mv.value)
)
SELECT p.name_given,
       pwm.stat,
       pwm.value
FROM players_with_max pwm
JOIN player p
  ON p.player_id = pwm.player_id
ORDER BY pwm.stat, p.name_given;