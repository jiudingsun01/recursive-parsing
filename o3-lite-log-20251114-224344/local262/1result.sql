WITH
-- 1. Best test score among NON-Stack models for each problem/version/step
non_stack AS (
    SELECT
        name,
        version,
        step,
        MAX(test_score) AS max_non_stack_score
    FROM model_score
    WHERE step IN (1, 2, 3)
      AND UPPER(model) NOT LIKE '%STACK%'
    GROUP BY name, version, step
),

-- 2. Best test score among Stack models for each problem/version/step
stack AS (
    SELECT
        name,
        version,
        step,
        MAX(test_score) AS stack_score
    FROM model_score
    WHERE step IN (1, 2, 3)
      AND UPPER(model) LIKE '%STACK%'
    GROUP BY name, version, step
),

-- 3. Steps where the Stack model outperforms every non-Stack model
better_stack_steps AS (
    SELECT
        ns.name,
        ns.version,
        ns.step
    FROM non_stack AS ns
    JOIN stack     AS st
      ON ns.name    = st.name
     AND ns.version = st.version
     AND ns.step    = st.step
    WHERE ns.max_non_stack_score < st.stack_score
),

-- 4. Count such steps per problem
better_counts AS (
    SELECT
        name,
        COUNT(*) AS better_step_cnt
    FROM better_stack_steps
    GROUP BY name
),

-- 5. Count how many times each problem appears in the solution table
solution_counts AS (
    SELECT
        name,
        COUNT(*) AS solution_cnt
    FROM solution
    GROUP BY name
)

-- 6. Return problems where (count of better steps) > (count in solution)
SELECT
    bc.name
FROM better_counts   AS bc
JOIN solution_counts AS sc
  ON bc.name = sc.name
WHERE bc.better_step_cnt > sc.solution_cnt;