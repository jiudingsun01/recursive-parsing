WITH non_stack AS (
    -- 1.  Max test-score of NON-"Stack" models for every (name,version,step)
    SELECT
        name,
        version,
        step,
        MAX(test_score) AS non_stack_max
    FROM model_score
    WHERE model NOT LIKE '%Stack%'
      AND step IN (1,2,3)
    GROUP BY name, version, step
),
stack AS (
    -- 2.  Max test-score of "Stack" models for the same (name,version,step)
    SELECT
        name,
        version,
        step,
        MAX(test_score) AS stack_score
    FROM model_score
    WHERE model LIKE '%Stack%'
      AND step IN (1,2,3)
    GROUP BY name, version, step
),
better_stack_steps AS (
    -- 3.  Keep the (name,version,step) where the Stack model beats any Non-Stack model
    SELECT
        ns.name,
        ns.version,
        ns.step
    FROM non_stack AS ns
    JOIN stack     AS st
      ON ns.name = st.name
     AND ns.version = st.version
     AND ns.step = st.step
    WHERE st.stack_score > ns.non_stack_max
),
cnt_better AS (
    -- 4.  Count such winning steps per problem
    SELECT
        name,
        COUNT(*) AS better_cnt
    FROM better_stack_steps
    GROUP BY name
),
cnt_solution AS (
    -- 5.  Count how many times each problem appears in the solution table
    SELECT
        name,
        COUNT(*) AS sol_cnt
    FROM solution
    GROUP BY name
)
-- 6.  Return the problems where the winning-steps count exceeds their occurrences in solution
SELECT
    cb.name
FROM cnt_better  AS cb
JOIN cnt_solution AS cs
  ON cb.name = cs.name
WHERE cb.better_cnt > cs.sol_cnt;