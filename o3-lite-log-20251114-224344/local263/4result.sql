WITH stack_vs AS (      -- compare Stack vs non-Stack scores for every step
    SELECT  name ,
            version ,
            step ,
            MAX(CASE WHEN model LIKE '%Stack%'      THEN test_score END) AS stack_score ,
            MAX(CASE WHEN model NOT LIKE '%Stack%' THEN test_score END) AS non_stack_max
    FROM    model_score
    GROUP BY name , version , step
),

status AS (              -- decide whether each (name,version) is strong or soft
    SELECT  name ,
            version ,
            CASE
                WHEN MAX(CASE WHEN stack_score > COALESCE(non_stack_max,-999) THEN 1 ELSE 0 END)=1
                     THEN 'strong'
                WHEN MAX(CASE WHEN stack_score = non_stack_max               THEN 1 ELSE 0 END)=1
                     THEN 'soft'
            END AS status
    FROM    stack_vs
    GROUP BY name , version
),

model_l1 AS (            -- distinct L1_model attached to every (name,version)
    SELECT  name , version , L1_model
    FROM    model
    GROUP BY name , version , L1_model
),

model_status AS (        -- pair each L1_model with the status of its (name,version)
    SELECT  ml.L1_model ,
            s.status
    FROM    model_l1  AS ml
    JOIN    status    AS s
           USING (name , version)
),

counts AS (              -- how many times every L1_model appears in each status
    SELECT  status ,
            L1_model ,
            COUNT(*) AS occurrences
    FROM    model_status
    GROUP BY status , L1_model
),

max_counts AS (          -- L1_model(s) with the highest count for each status
    SELECT  c.*
    FROM    counts c
    JOIN   (SELECT status , MAX(occurrences) AS mx
            FROM   counts
            GROUP  BY status) m
    ON     c.status = m.status
       AND c.occurrences = m.mx
)

SELECT  status ,
        L1_model ,
        occurrences
FROM    max_counts
ORDER BY status , L1_model;