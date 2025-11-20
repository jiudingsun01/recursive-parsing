WITH dr_results AS (
    SELECT
        res.driver_id,
        r.year,
        r.round,
        res.constructor_id,
        ROW_NUMBER() OVER (
            PARTITION BY res.driver_id, r.year
            ORDER BY r.round
        ) AS rn_first,
        ROW_NUMBER() OVER (
            PARTITION BY res.driver_id, r.year
            ORDER BY r.round DESC
        ) AS rn_last
    FROM results AS res
    JOIN races   AS r ON r.race_id = res.race_id
    WHERE r.year BETWEEN 1950 AND 1959
),
driver_seasons AS (
    SELECT
        driver_id,
        year,
        COUNT(DISTINCT round)               AS race_cnt,
        MAX(CASE WHEN rn_first = 1 THEN constructor_id END) AS first_constr,
        MAX(CASE WHEN rn_last  = 1 THEN constructor_id END) AS last_constr
    FROM dr_results
    GROUP BY driver_id, year
    HAVING race_cnt >= 2
       AND first_constr = last_constr          -- same constructor in first & last race
)
SELECT DISTINCT
       d.forename || ' ' || d.surname AS driver_name
FROM driver_seasons ds
JOIN drivers        d ON d.driver_id = ds.driver_id
ORDER BY driver_name;