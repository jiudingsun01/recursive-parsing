WITH per_step AS (       /* 1.  For every (name,version,step) keep the best “Stack” score and the best non-Stack score */
    SELECT
        ms.name,
        ms.version,
        ms.step,
        MAX(CASE WHEN ms.model LIKE '%Stack%'        THEN ms.test_score END) AS stack_score,
        MAX(CASE WHEN ms.model NOT LIKE '%Stack%'    THEN ms.test_score END) AS best_non_stack_score
    FROM model_score AS ms
    GROUP BY ms.name , ms.version , ms.step
),
/* 2.  Decide, for every (name,version), whether it is “strong” or “soft”                */
model_status AS (
    SELECT
        name,
        version,
        CASE
            WHEN MAX(CASE WHEN stack_score  > best_non_stack_score THEN 1 ELSE 0 END)=1 THEN 'strong'
            WHEN MAX(CASE WHEN stack_score == best_non_stack_score THEN 1 ELSE 0 END)=1 THEN 'soft'
        END AS status
    FROM per_step
    WHERE stack_score IS NOT NULL                    -- only consider models where a Stack exists
    GROUP BY name , version
),
/* 3.  Get the L1_model attached to each (name,version); assume one per model            */
model_l1 AS (
    SELECT
        name,
        version,
        MIN(L1_model) AS L1_model                     -- unique per (name,version)
    FROM model
    GROUP BY name , version
),
/* 4.  Combine status with its L1_model                                                  */
combined AS (
    SELECT
        ml.L1_model,
        ms.status
    FROM model_status AS ms
    JOIN model_l1    AS ml
          USING (name,version)
    WHERE ms.status IN ('strong','soft')
),
/* 5.  Count how many times each L1_model appears with every status                      */
counts AS (
    SELECT
        status,
        L1_model,
        COUNT(*) AS occurrences
    FROM combined
    GROUP BY status , L1_model
),
/* 6.  For each status keep the L1_model(s) with the highest count                       */
max_per_status AS (
    SELECT
        c1.status,
        c1.L1_model,
        c1.occurrences
    FROM counts AS c1
    JOIN (
        SELECT
            status,
            MAX(occurrences) AS max_occ
        FROM counts
        GROUP BY status
    ) AS m
      ON  c1.status = m.status
      AND c1.occurrences = m.max_occ
)
/* 7.  Final result: for every status, the most frequent L1_model and its count          */
SELECT
    status,
    L1_model,
    occurrences
FROM max_per_status
ORDER BY status , L1_model;