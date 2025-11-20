WITH step_comparison AS (
    /* For every (name, version, step) get the Stack test-score and the
       best (max) non-Stack test-score                             */
    SELECT
        name,
        version,
        step,
        MAX(CASE WHEN model LIKE '%STACK%' THEN test_score END)     AS stack_score,
        MAX(CASE WHEN model NOT LIKE '%STACK%' THEN test_score END) AS best_non_stack
    FROM model_score
    GROUP BY name, version, step
    HAVING stack_score IS NOT NULL                -- keep steps that contain a Stack model
),
model_status AS (
    /* Decide if, for a (name,version), Stack is ever stronger or ties */
    SELECT
        name,
        version,
        MAX(CASE WHEN stack_score >  best_non_stack THEN 1 ELSE 0 END) AS has_strong,
        MAX(CASE WHEN stack_score =  best_non_stack THEN 1 ELSE 0 END) AS has_soft
    FROM step_comparison
    GROUP BY name, version
),
model_status_final AS (
    /* Assign overall status per (name,version)                         */
    SELECT
        name,
        version,
        CASE
            WHEN has_strong = 1 THEN 'strong'
            WHEN has_soft   = 1 THEN 'soft'
        END AS status
    FROM model_status
    WHERE has_strong = 1 OR has_soft = 1          -- keep only strong/soft models
),
l1_by_model AS (
    /* One row per (name,version) with its L1_model (take distinct)     */
    SELECT DISTINCT
        name,
        version,
        L1_model
    FROM model
),
status_l1_counts AS (
    /* Count how many times each L1_model appears under each status      */
    SELECT
        msf.status,
        lbm.L1_model,
        COUNT(*) AS occurrences
    FROM model_status_final  AS msf
    JOIN l1_by_model         AS lbm  USING (name, version)
    GROUP BY msf.status, lbm.L1_model
),
ranked AS (
    /* Rank L1_models within each status by occurrence (highest first)  */
    SELECT
        status,
        L1_model,
        occurrences,
        RANK() OVER (PARTITION BY status ORDER BY occurrences DESC) AS rnk
    FROM status_l1_counts
)
SELECT
    status,
    L1_model,
    occurrences
FROM ranked
WHERE rnk = 1          -- keep the most frequent L1_model(s) per status
ORDER BY status, L1_model;