WITH nonstack AS (
    SELECT 
        name,
        version,
        step,
        MAX(test_score) AS max_nonstack
    FROM model_score
    WHERE model NOT LIKE '%Stack%' 
      AND step IN (1,2,3)
    GROUP BY name, version, step
),
stack AS (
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
compare AS (
    /* keep only (name, version, step) where stack outperforms best non-stack */
    SELECT 
        ns.name,
        ns.version,
        ns.step
    FROM nonstack ns
    JOIN stack st
          ON ns.name   = st.name
         AND ns.version = st.version
         AND ns.step    = st.step
    WHERE ns.max_nonstack < st.stack_score
),
compare_counts AS (
    SELECT 
        name,
        COUNT(*) AS outperform_cnt   -- how many (version,step) satisfy the condition
    FROM compare
    GROUP BY name
),
solution_counts AS (
    SELECT 
        name,
        COUNT(*) AS solution_cnt      -- how many times the problem appears in solution table
    FROM solution
    GROUP BY name
)
SELECT 
    c.name
FROM compare_counts c
JOIN solution_counts s
  ON c.name = s.name
WHERE c.outperform_cnt > s.solution_cnt;