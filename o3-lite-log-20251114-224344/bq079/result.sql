/*  ---------------------------------------------------------------
    State having the largest TIMBERLAND and FORESTLAND acreage
    (considering only the most-recent evaluation-group per state
     that has an evaluation-type = 'EXPCURR')
    --------------------------------------------------------------- */

WITH latest_eval_grp AS (       -- newest EXPCURR evaluation-group per state
  SELECT
    g.state_code,
    ARRAY_AGG(STRUCT(
         g.evaluation_group_sequence_number,
         g.evaluation_group,
         g.evaluation_group_description,
         g.pop_evaluation_group_created_date
    )
    ORDER BY g.pop_evaluation_group_created_date DESC,   -- newest first
             g.evaluation_group DESC
    LIMIT 1)[OFFSET(0)]                                  AS grp
  FROM `bigquery-public-data.usfs_fia.population_evaluation_group`  AS g
  JOIN `bigquery-public-data.usfs_fia.population_evaluation_type`   AS t
    ON t.evaluation_group_sequence_number = g.evaluation_group_sequence_number
  WHERE t.evaluation_type = 'EXPCURR'
  GROUP BY g.state_code
),

pop_latest AS (           -- Population rows that belong to the latest groups
  SELECT p.*
  FROM   `bigquery-public-data.usfs_fia.population` AS p
  JOIN   latest_eval_grp AS lg
         ON p.evaluation_group_sequence_number = lg.grp.evaluation_group_sequence_number
),

cond_expanded AS (        -- attach condition rows & compute acres
  SELECT
    c.state_code                                                   AS state_code,
    lg.grp.evaluation_group                                        AS evaluation_group,
    c.state_code_name                                              AS state_name,
    -- adjusted expansion factor (acres) for this condition record
    c.condition_proportion_unadjusted
      * p.expansion_factor
      * CASE c.proportion_basis
          WHEN 'MACR' THEN IFNULL(NULLIF(p.adjustment_factor_for_the_macroplot ,0),1)
          WHEN 'SUBP' THEN IFNULL(NULLIF(p.adjustment_factor_for_the_subplot ,0),1)
          ELSE 1
        END                                                        AS acres,
    -- flags for timberland / forestland
    CASE
      WHEN c.condition_status_code = 1
           AND c.reserved_status_code = 0
           AND c.site_productivity_class_code BETWEEN 1 AND 6
      THEN 1 ELSE 0 END                                            AS is_timberland,
    CASE WHEN c.condition_status_code = 1 THEN 1 ELSE 0 END        AS is_forestland
  FROM   pop_latest                    AS p
  JOIN   latest_eval_grp               AS lg
         ON p.evaluation_group_sequence_number = lg.grp.evaluation_group_sequence_number
  JOIN   `bigquery-public-data.usfs_fia.condition` AS c
         ON  c.plot_sequence_number = p.plot_sequence_number
         AND c.inventory_year       = p.inventory_year
         AND c.proportion_basis IN ('MACR','SUBP')      -- needed for acreage
)

-- aggregate acres by state for each category
, timber_state AS (
  SELECT
    state_code,
    evaluation_group,
    state_name,
    SUM(acres) AS total_acres
  FROM cond_expanded
  WHERE is_timberland = 1
  GROUP BY state_code, evaluation_group, state_name
),
forest_state AS (
  SELECT
    state_code,
    evaluation_group,
    state_name,
    SUM(acres) AS total_acres
  FROM cond_expanded
  WHERE is_forestland = 1
  GROUP BY state_code, evaluation_group, state_name
),

-- take max per category
max_timber AS (
  SELECT *
  FROM   timber_state
  ORDER BY total_acres DESC
  LIMIT 1
),
max_forest AS (
  SELECT *
  FROM   forest_state
  ORDER BY total_acres DESC
  LIMIT 1
)

-- final combined answer
SELECT 'Timberland' AS land_category,
       state_code,
       evaluation_group,
       state_name,
       total_acres
FROM   max_timber

UNION ALL

SELECT 'Forestland' AS land_category,
       state_code,
       evaluation_group,
       state_name,
       total_acres
FROM   max_forest;