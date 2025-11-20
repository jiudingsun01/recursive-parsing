WITH  -- 1. one L1_model per (name,version)  (take the first recorded step) 
min_step AS (
    SELECT name ,
           version ,
           MIN(step) AS min_step
    FROM   model
    GROUP  BY name , version
),
l1_model_map AS (
    SELECT m.name ,
           m.version ,
           m.L1_model
    FROM   model m
           JOIN min_step ms
             ON m.name    = ms.name
            AND m.version = ms.version
            AND m.step    = ms.min_step
),

-- 2. best non-Stack score per step
non_stack_max AS (
    SELECT name ,
           version ,
           step ,
           MAX(test_score) AS max_non_stack
    FROM   model_score
    WHERE  model <> 'Stack'
    GROUP  BY name , version , step
),

-- 3. Stack score per step
stack_scores AS (
    SELECT name ,
           version ,
           step ,
           test_score AS stack_test_score
    FROM   model_score
    WHERE  model = 'Stack'
),

-- 4. comparison of Stack vs non-Stack, step by step
cmp AS (
    SELECT n.name ,
           n.version ,
           n.step ,
           n.max_non_stack ,
           s.stack_test_score
    FROM   non_stack_max n
           JOIN stack_scores s
             ON n.name    = s.name
            AND n.version = s.version
            AND n.step    = s.step
),

-- 5. models that are strong (Stack strictly better in at least one step)
strong_models AS (
    SELECT DISTINCT name ,
                    version
    FROM   cmp
    WHERE  max_non_stack < stack_test_score
),

-- 6. models that are soft (equal but never strictly better)
soft_models AS (
    SELECT DISTINCT c.name ,
                    c.version
    FROM   cmp c
           LEFT JOIN strong_models s
                  ON c.name    = s.name
                 AND c.version = s.version
    WHERE  s.name IS NULL         -- not already strong
      AND  c.max_non_stack = c.stack_test_score
),

-- 7. status + L1_model for each (name,version)
status_l1 AS (
    SELECT lm.name ,
           lm.version ,
           lm.L1_model ,
           CASE
               WHEN sm.name IS NOT NULL THEN 'strong'
               WHEN so.name IS NOT NULL THEN 'soft'
           END AS status
    FROM   l1_model_map lm
           LEFT JOIN strong_models sm
                  ON lm.name    = sm.name
                 AND lm.version = sm.version
           LEFT JOIN soft_models  so
                  ON lm.name    = so.name
                 AND lm.version = so.version
    WHERE  sm.name IS NOT NULL OR so.name IS NOT NULL
),

-- 8. occurrences of each L1_model per status
cnt_status AS (
    SELECT status ,
           L1_model ,
           COUNT(*) AS cnt
    FROM   status_l1
    GROUP  BY status , L1_model
),

-- 9. rank the L1_models per status by their counts
ranked AS (
    SELECT status ,
           L1_model ,
           cnt ,
           ROW_NUMBER() OVER (PARTITION BY status ORDER BY cnt DESC) AS rn
    FROM   cnt_status
)

-- 10. return the most frequent L1_model for each status
SELECT status ,
       L1_model ,
       cnt AS occurrences
FROM   ranked
WHERE  rn = 1;