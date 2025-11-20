WITH
max_games AS (
    SELECT g AS value
    FROM batting
    ORDER BY g DESC
    LIMIT 1
),
max_runs AS (
    SELECT r AS value
    FROM batting
    ORDER BY r DESC
    LIMIT 1
),
max_hits AS (
    SELECT h AS value
    FROM batting
    ORDER BY h DESC
    LIMIT 1
),
max_hr AS (
    SELECT hr AS value
    FROM batting
    ORDER BY hr DESC
    LIMIT 1
)

SELECT 'Games Played' AS category,
       p.name_given,
       b.g AS score_value
FROM batting b
JOIN player p USING(player_id)
JOIN max_games mg ON b.g = mg.value

UNION ALL

SELECT 'Runs' AS category,
       p.name_given,
       b.r AS score_value
FROM batting b
JOIN player p USING(player_id)
JOIN max_runs mr ON b.r = mr.value

UNION ALL

SELECT 'Hits' AS category,
       p.name_given,
       b.h AS score_value
FROM batting b
JOIN player p USING(player_id)
JOIN max_hits mh ON b.h = mh.value

UNION ALL

SELECT 'Home Runs' AS category,
       p.name_given,
       b.hr AS score_value
FROM batting b
JOIN player p USING(player_id)
JOIN max_hr mhr ON b.hr = mhr.value

ORDER BY category, name_given;