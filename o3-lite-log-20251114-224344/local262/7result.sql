WITH model_scores AS (
    SELECT 
        "name",
        "version",
        "step",
        MAX(CASE WHEN LOWER("model") = 'stack' THEN "test_score" END)  AS stack_score,
        MAX(CASE WHEN LOWER("model") <> 'stack' THEN "test_score" END) AS non_stack_max
    FROM "model_score"
    WHERE "step" IN (1, 2, 3)
    GROUP BY "name", "version", "step"
),
better_stack AS (
    -- keep only (name,version,step) where Stack beats every non-Stack model
    SELECT "name"
    FROM model_scores
    WHERE stack_score IS NOT NULL
      AND non_stack_max IS NOT NULL
      AND non_stack_max < stack_score
),
count_better AS (
    SELECT "name", COUNT(*) AS better_cnt
    FROM better_stack
    GROUP BY "name"
),
count_solution AS (
    SELECT "name", COUNT(*) AS sol_cnt
    FROM "solution"
    GROUP BY "name"
)
SELECT b."name"
FROM count_better b
JOIN count_solution s
  ON b."name" = s."name"
WHERE b.better_cnt > s.sol_cnt;