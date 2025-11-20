WITH state_population AS (
    SELECT
        state,
        COUNT(*) AS total_population
    FROM alien_data
    GROUP BY state
),
top_10_states AS (
    SELECT state
    FROM state_population
    ORDER BY total_population DESC
    LIMIT 10
),
state_stats AS (
    SELECT
        a.state,
        COUNT(*) AS total_population,
        SUM(CASE WHEN a.aggressive = 0 THEN 1 ELSE 0 END) AS friendly_count,
        SUM(CASE WHEN a.aggressive = 1 THEN 1 ELSE 0 END) AS hostile_count,
        AVG(a.age) AS avg_age
    FROM alien_data a
    JOIN top_10_states t
        ON a.state = t.state
    GROUP BY a.state
)
SELECT
    COUNT(*) AS num_states
FROM state_stats
WHERE friendly_count > hostile_count    -- higher percentage of friendly aliens
  AND avg_age > 200;                    -- average age exceeding 200