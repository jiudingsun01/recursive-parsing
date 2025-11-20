WITH state_pop AS (
    SELECT 
        state,
        COUNT(*) AS total_aliens
    FROM alien_data
    GROUP BY state
),
top_states AS (
    SELECT 
        state
    FROM state_pop
    ORDER BY total_aliens DESC
    LIMIT 10
),
state_stats AS (
    SELECT
        ad.state,
        COUNT(*)                                         AS total_aliens,
        SUM(CASE WHEN ad.aggressive = 0 THEN 1 ELSE 0 END) AS friendly_cnt,
        SUM(CASE WHEN ad.aggressive = 1 THEN 1 ELSE 0 END) AS hostile_cnt,
        AVG(ad.age)                                       AS avg_age
    FROM alien_data ad
    JOIN top_states ts ON ad.state = ts.state
    GROUP BY ad.state
)
SELECT 
    COUNT(*) AS num_states_friendly_majority_age_gt_200
FROM state_stats
WHERE friendly_cnt > hostile_cnt
  AND avg_age > 200;