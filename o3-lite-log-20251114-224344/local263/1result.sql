WITH step_summary AS (
    /* 1.  For every (name, version, step) keep the best “Stack” score
           and the best non-“Stack” score                                 */
    SELECT  ms.name,
            ms.version,
            ms.step,
            MAX(CASE WHEN ms.model NOT LIKE '%Stack%' THEN ms.test_score END)  AS max_non_stack_test,
            MAX(CASE WHEN ms.model  LIKE '%Stack%' THEN ms.test_score END)     AS stack_test_score
    FROM    model_score AS ms
    GROUP BY ms.name, ms.version, ms.step
),

step_status AS (
    /* 2.  Decide, step by step, whether it is “strong”, “soft”, or none   */
    SELECT  name,
            version,
            step,
            CASE
                 WHEN stack_test_score IS NOT NULL
                      AND max_non_stack_test IS NOT NULL
                      AND stack_test_score > max_non_stack_test  THEN 'strong'
                 WHEN stack_test_score IS NOT NULL
                      AND max_non_stack_test IS NOT NULL
                      AND stack_test_score = max_non_stack_test THEN 'soft'
            END AS step_status
    FROM    step_summary
),

model_status AS (
    /* 3.  Aggregate step results to a single status per (name, version)   */
    SELECT  name,
            version,
            CASE
                 WHEN SUM(CASE WHEN step_status = 'strong' THEN 1 ELSE 0 END) > 0
                      THEN 'strong'
                 WHEN SUM(CASE WHEN step_status = 'soft'   THEN 1 ELSE 0 END) > 0
                      THEN 'soft'
            END AS status
    FROM    step_status
    GROUP BY name, version
    HAVING  status IS NOT NULL                 -- keep only strong/soft
),

model_l1 AS (
    /* 4.  One L1_model per (name, version)                                */
    SELECT  name,
            version,
            MAX(L1_model) AS L1_model          -- they are normally identical
    FROM    model
    GROUP BY name, version
),

status_l1 AS (
    /* 5.  Attach the L1_model to every strong/soft model                  */
    SELECT  ml.L1_model,
            ms.status
    FROM    model_status AS ms
    JOIN    model_l1     AS ml
           ON ml.name = ms.name
          AND ml.version = ms.version
),

count_status AS (
    /* 6.  Count how many times each L1_model appears in every status      */
    SELECT  status,
            L1_model,
            COUNT(*) AS cnt,
            ROW_NUMBER() OVER (PARTITION BY status
                               ORDER BY COUNT(*) DESC, L1_model) AS rn
    FROM    status_l1
    GROUP BY status, L1_model
)

-- 7.  Keep, for every status, the L1_model with the highest occurrence
SELECT  status,
        L1_model,
        cnt
FROM    count_status
WHERE   rn = 1;