WITH stack_vs_non AS (         -- 1.  stack score vs. best non-stack score for every (name,version,step)
    SELECT  ms.name ,
            ms.version ,
            ms.step ,
            MAX( CASE WHEN ms.model LIKE '%Stack%'     THEN ms.test_score END ) AS stack_score ,
            MAX( CASE WHEN ms.model NOT LIKE '%Stack%' THEN ms.test_score END ) AS non_stack_best
    FROM    model_score ms
    GROUP BY ms.name , ms.version , ms.step
),
model_status AS (              -- 2.  decide, for every (name,version), if it is strong / soft
    SELECT  name ,
            version ,
            MAX( CASE WHEN stack_score IS NOT NULL
                       AND non_stack_best IS NOT NULL
                       AND stack_score > non_stack_best  THEN 1 ELSE 0 END ) AS is_strong ,
            MAX( CASE WHEN stack_score IS NOT NULL
                       AND non_stack_best IS NOT NULL
                       AND stack_score = non_stack_best THEN 1 ELSE 0 END ) AS is_soft
    FROM    stack_vs_non
    GROUP BY name , version
),
final_status AS (               -- 3.  keep only models that got a status
    SELECT  name ,
            version ,
            CASE WHEN is_strong = 1 THEN 'strong'
                 WHEN is_soft   = 1 THEN 'soft'
            END AS status
    FROM    model_status
    WHERE   is_strong = 1 OR is_soft = 1
),
l1_per_model AS (               -- 4.  L1_model for every (name,version)
    SELECT  name , version , L1_model
    FROM    model
    GROUP BY name , version , L1_model
),
status_with_l1 AS (             -- 5.  attach L1_model to the status
    SELECT  fs.status ,
            l1.L1_model ,
            fs.name ,
            fs.version
    FROM    final_status fs
    JOIN    l1_per_model l1
           ON l1.name    = fs.name
          AND l1.version = fs.version
),
cnt AS (                        -- 6.  how many times each L1_model appears in each status
    SELECT  status ,
            L1_model ,
            COUNT( DISTINCT name || ':' || version ) AS occ
    FROM    status_with_l1
    GROUP BY status , L1_model
),
max_cnt AS (                    -- 7.  biggest count for every status
    SELECT  status , MAX(occ) AS max_occ
    FROM    cnt
    GROUP BY status
)
SELECT  c.status ,
        c.L1_model ,
        c.occ
FROM    cnt c
JOIN    max_cnt m
  ON    m.status = c.status
 AND    m.max_occ = c.occ          -- keep only the L1_model(s) with the highest occurrence
ORDER BY c.status ;