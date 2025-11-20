WITH step_scores AS (
    /* 1.  For every (name, version, step) keep the Stack score and the best non-Stack score */
    SELECT
        name,
        version,
        step,
        MAX(CASE WHEN model LIKE '%Stack%'      THEN test_score END) AS stack_score,
        MAX(CASE WHEN model NOT LIKE '%Stack%'  THEN test_score END) AS non_stack_best
    FROM model_score
    GROUP BY name, version, step
    HAVING stack_score IS NOT NULL              -- need a Stack model for the comparison
       AND non_stack_best IS NOT NULL           -- need at least one non-Stack model
),
model_status AS (
    /* 2.  Decide if each (name, version) is “strong” or “soft” */
    SELECT
        name,
        version,
        CASE
            WHEN MAX(CASE WHEN stack_score > non_stack_best THEN 1 ELSE 0 END) = 1 THEN 'strong'
            WHEN MAX(CASE WHEN stack_score = non_stack_best THEN 1 ELSE 0 END) = 1 THEN 'soft'
        END AS status
    FROM step_scores
    GROUP BY name, version
),
status_l1 AS (
    /* 3.  Attach every L1_model (from any step) to its model status */
    SELECT
        m.L1_model,
        ms.status
    FROM model          AS m
    JOIN model_status   AS ms
          ON m.name = ms.name
         AND m.version = ms.version
    WHERE ms.status IS NOT NULL
),
l1_counts AS (
    /* 4.  Count how many times every L1_model occurs for each status */
    SELECT
        status,
        L1_model,
        COUNT(*) AS cnt
    FROM status_l1
    GROUP BY status, L1_model
),
ranked AS (
    /* 5.  Rank the L1_models inside each status by their occurrence */
    SELECT
        status,
        L1_model,
        cnt,
        RANK() OVER (PARTITION BY status ORDER BY cnt DESC) AS rnk
    FROM l1_counts
)
SELECT
    status,
    L1_model,
    cnt AS occurrences
FROM ranked
WHERE rnk = 1                     -- keep the most frequent one(s) per status
ORDER BY status;