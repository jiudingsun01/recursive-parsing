WITH perf AS (
    /* For every problem–version–step (restricted to steps 1-3) keep
       1) the best “Stack” test score
       2) the best non-“Stack” test score                              */
    SELECT
        ms.name,
        ms.version,
        ms.step,
        MAX(CASE WHEN ms.model LIKE '%Stack%' THEN ms.test_score END)   AS stack_score,
        MAX(CASE WHEN ms.model NOT LIKE '%Stack%' THEN ms.test_score END) AS best_non_stack
    FROM model_score AS ms
    WHERE ms.step IN (1,2,3)
    GROUP BY ms.name, ms.version, ms.step
),
/* Steps where the Stack model (if present) beats every non-Stack model */
wins AS (
    SELECT p.name
    FROM   perf AS p
    WHERE  p.stack_score IS NOT NULL
           AND (p.best_non_stack IS NULL OR p.stack_score > p.best_non_stack)
),
/* Count such winning (name,version,step) combinations per problem */
win_counts AS (
    SELECT name, COUNT(*) AS win_cnt
    FROM   wins
    GROUP BY name
),
/* Count how many times each problem appears in the solution table */
solution_counts AS (
    SELECT name, COUNT(*) AS sol_cnt
    FROM   solution
    GROUP BY name
)
/* Return problems whose “winning” count exceeds their solution count */
SELECT wc.name
FROM   win_counts      AS wc
JOIN   solution_counts AS sc
       ON wc.name = sc.name
WHERE  wc.win_cnt > sc.sol_cnt;