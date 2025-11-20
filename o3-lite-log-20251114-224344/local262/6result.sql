WITH stack_scores AS (
    -- Test scores of the “Stack” models for steps 1-3
    SELECT 
        name,
        version,
        step,
        test_score               AS stack_test_score
    FROM model_score
    WHERE step IN (1,2,3)
      AND UPPER(model) LIKE '%STACK%'
),
non_stack_max AS (
    -- Maximum test score among NON-“Stack” models for the same (name,version,step)
    SELECT 
        name,
        version,
        step,
        MAX(test_score)          AS max_non_stack_test_score
    FROM model_score
    WHERE step IN (1,2,3)
      AND UPPER(model) NOT LIKE '%STACK%'
    GROUP BY name, version, step
),
better_stack AS (
    -- Keep only (name,version,step) where the best “Stack” beats every non-“Stack”
    SELECT 
        s.name,
        s.version,
        s.step
    FROM stack_scores     AS s
    JOIN non_stack_max    AS n
      ON s.name = n.name
     AND s.version = n.version
     AND s.step = n.step
    WHERE s.stack_test_score > n.max_non_stack_test_score
),
cnt_better AS (
    -- Count such occurrences per problem
    SELECT 
        name,
        COUNT(*) AS better_cnt
    FROM better_stack
    GROUP BY name
),
cnt_solution AS (
    -- Count how many times each problem appears in the solution table
    SELECT 
        name,
        COUNT(*) AS sol_cnt
    FROM solution
    GROUP BY name
)
-- Problems whose “better-Stack” occurrences exceed their presence in solution
SELECT 
    c.name
FROM cnt_better AS c
JOIN cnt_solution AS s
  ON c.name = s.name
WHERE c.better_cnt > s.sol_cnt;