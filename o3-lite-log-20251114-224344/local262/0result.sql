WITH stack AS (
    SELECT 
        name, 
        version, 
        step, 
        test_score AS stack_score
    FROM model_score
    WHERE model LIKE '%Stack%'
),
non_stack AS (
    SELECT 
        name, 
        version, 
        step, 
        MAX(test_score) AS max_non_stack
    FROM model_score
    WHERE model NOT LIKE '%Stack%'
    GROUP BY name, version, step
),
compare AS (
    SELECT 
        ns.name, 
        ns.version, 
        ns.step
    FROM non_stack ns
    JOIN stack s
      ON ns.name = s.name
     AND ns.version = s.version
     AND ns.step = s.step
    WHERE ns.max_non_stack < s.stack_score
),
count_compare AS (
    SELECT 
        name, 
        COUNT(*) AS cnt_compare
    FROM compare
    GROUP BY name
),
solution_count AS (
    SELECT 
        name, 
        COUNT(*) AS cnt_solution
    FROM solution
    GROUP BY name
)
SELECT 
    cc.name
FROM count_compare cc
JOIN solution_count sc 
  ON cc.name = sc.name
WHERE cc.cnt_compare > sc.cnt_solution;