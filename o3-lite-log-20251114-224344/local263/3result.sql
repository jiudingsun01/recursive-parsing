WITH non_stack_max AS (                -- best non-Stack score for every step
    SELECT name,
           version,
           step,
           MAX(test_score) AS non_stack_max
    FROM   model_score
    WHERE  model <> 'Stack'
    GROUP  BY name, version, step
),
stack_scores AS (                      -- Stack score for every step
    SELECT name,
           version,
           step,
           test_score AS stack_test
    FROM   model_score
    WHERE  model = 'Stack'
),
comp AS (                              -- compare Stack vs non-Stack for each step
    SELECT n.name,
           n.version,
           n.step,
           CASE WHEN s.stack_test > n.non_stack_max THEN 1 ELSE 0 END AS strong_flag,
           CASE WHEN s.stack_test = n.non_stack_max THEN 1 ELSE 0 END AS soft_flag
    FROM   non_stack_max n
    JOIN   stack_scores  s
           ON  s.name    = n.name
           AND s.version = n.version
           AND s.step    = n.step
),
statuses AS (                          -- status of every (name,version)
    SELECT name,
           version,
           CASE
               WHEN MAX(strong_flag) = 1                      THEN 'strong'
               WHEN MAX(strong_flag) = 0
                    AND MAX(soft_flag)  = 1                  THEN 'soft'
           END AS status
    FROM   comp
    GROUP  BY name, version
    HAVING status IS NOT NULL
),
model_status AS (                      -- attach L1_model to every status
    SELECT m.name,
           m.version,
           m.L1_model,
           s.status
    FROM   model     m
    JOIN   statuses  s
           ON  s.name    = m.name
           AND s.version = m.version
),
status_counts AS (                     -- how many times each L1_model occurs per status
    SELECT status,
           L1_model,
           COUNT(*) AS cnt
    FROM   model_status
    GROUP  BY status, L1_model
),
best_per_status AS (                   -- highest occurring L1_model for each status
    SELECT sc1.status,
           sc1.L1_model,
           sc1.cnt
    FROM   status_counts sc1
    JOIN  (
            SELECT status,
                   MAX(cnt) AS max_cnt
            FROM   status_counts
            GROUP  BY status
          ) sc2
      ON  sc1.status = sc2.status
     AND sc1.cnt    = sc2.max_cnt
)
SELECT status,
       L1_model,
       cnt AS occurrence_count
FROM   best_per_status
ORDER  BY status;