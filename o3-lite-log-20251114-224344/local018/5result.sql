WITH collision_year AS (
    SELECT 
        ci.db_year AS year,
        c.pcf_violation_category AS category
    FROM collisions AS c
    JOIN case_ids  AS ci
        ON c.case_id = ci.case_id
    WHERE ci.db_year IN (2011, 2021)
),
top_category AS (
    -- Find the most common primary collision-factor violation category in 2021
    SELECT category
    FROM collision_year
    WHERE year = 2021
    GROUP BY category
    ORDER BY COUNT(*) DESC
    LIMIT 1
),
yearly_counts AS (
    -- For 2011 and 2021, count total crashes
    -- and crashes in the top 2021 category
    SELECT
        year,
        COUNT(*) AS total_cnt,
        SUM(
            CASE 
                WHEN category = (SELECT category FROM top_category) 
                THEN 1 ELSE 0 
            END
        ) AS cat_cnt
    FROM collision_year
    GROUP BY year
)
-- Compute the percentage-point decrease
SELECT
    ROUND(
        (SELECT cat_cnt * 100.0 / total_cnt 
         FROM yearly_counts 
         WHERE year = 2011)
      -
        (SELECT cat_cnt * 100.0 / total_cnt 
         FROM yearly_counts 
         WHERE year = 2021)
    , 4) AS percentage_point_decrease;