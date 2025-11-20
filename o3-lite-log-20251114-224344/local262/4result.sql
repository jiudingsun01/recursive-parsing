WITH non_stack_max AS (
    /* Maximum test score for every non-"Stack" model per problem / version / step (steps 1-3) */
    SELECT
        name,
        version,
        step,
        MAX(test_score) AS max_non_stack
    FROM model_score
    WHERE model NOT LIKE '%Stack%'
      AND step IN (1,2,3)
    GROUP BY name, version, step
),
stack_scores AS (
    /* Test score of the "Stack" model for the same problem / version / step (steps 1-3) */
    SELECT
        name,
        version,
        step,
        test_score AS stack_score
    FROM model_score
    WHERE model LIKE '%Stack%'
      AND step IN (1,2,3)
),
better_than_all AS (
    /* Keep only the combinations where the "Stack" model beats every non-"Stack" model */
    SELECT
        ns.name,
        ns.version,
        ns.step
    FROM non_stack_max ns
    JOIN stack_scores st
      ON ns.name = st.name
     AND ns.version = st.version
     AND ns.step = st.step
    WHERE st.stack_score > ns.max_non_stack
),
better_counts AS (
    /* Count such occurrences (version + step) per problem */
    SELECT
        name,
        COUNT(*) AS num_better_occurrences
    FROM better_than_all
    GROUP BY name
),
solution_counts AS (
    /* Total number of rows each problem has in the solution table */
    SELECT
        name,
        COUNT(*) AS num_solution_rows
    FROM solution
    GROUP BY name
)
/* Final selection: problems where "better" occurrences exceed total solution rows */
SELECT
    bc.name
FROM better_counts bc
JOIN solution_counts sc
  ON bc.name = sc.name
WHERE bc.num_better_occurrences > sc.num_solution_rows;