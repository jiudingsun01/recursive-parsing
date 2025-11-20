WITH latest_eval_per_state AS (              -- 1.  latest evaluation group (by code) per State for EXPCURR
  SELECT
    state_code,
    MAX(evaluation_group) AS latest_eval_group
  FROM `bigquery-public-data.usfs_fia.population`
  WHERE evaluation_type = 'EXPCURR'
  GROUP BY state_code
),
pop_latest AS (                              -- 2. keep only population rows that belong to those latest groups
  SELECT  p.*
  FROM `bigquery-public-data.usfs_fia.population` AS p
  JOIN latest_eval_per_state AS le
    ON  p.state_code = le.state_code
    AND p.evaluation_group = le.latest_eval_group
    AND p.evaluation_type = 'EXPCURR'
),
cond_pop AS (                                -- 3. join conditions to population rows
  SELECT
    p.state_code,
    p.evaluation_group,
    p.location_name        AS state_name,
    c.condition_status_code,
    c.reserved_status_code,
    c.site_productivity_class_code,
    c.proportion_basis,
    c.macroplot_proportion_unadjusted,
    c.subplot_proportion_unadjusted,
    p.expansion_factor,
    p.adjustment_factor_for_the_macroplot,
    p.adjustment_factor_for_the_subplot
  FROM pop_latest AS p
  JOIN `bigquery-public-data.usfs_fia.condition` AS c
    ON  c.plot_sequence_number = p.plot_sequence_number
    AND c.inventory_year     = p.inventory_year
    AND c.state_code         = p.state_code
),
cond_with_acres AS (                         -- 4. compute adjusted expansion-factor (acres) per condition
  SELECT
    state_code,
    evaluation_group,
    state_name,
    condition_status_code,
    reserved_status_code,
    site_productivity_class_code,
    CASE
      WHEN proportion_basis = 'MACR'
           THEN COALESCE(expansion_factor,0)
                * COALESCE(macroplot_proportion_unadjusted,1)
                * CASE WHEN adjustment_factor_for_the_macroplot > 0
                       THEN adjustment_factor_for_the_macroplot
                       ELSE 1 END
      WHEN proportion_basis = 'SUBP'
           THEN COALESCE(expansion_factor,0)
                * COALESCE(subplot_proportion_unadjusted,1)
                * CASE WHEN adjustment_factor_for_the_subplot > 0
                       THEN adjustment_factor_for_the_subplot
                       ELSE 1 END
      ELSE 0
    END AS adj_acres
  FROM cond_pop
),
sums AS (                                    -- 5. summarise acres for forestland & timberland
  SELECT
    state_code,
    ANY_VALUE(state_name) AS state_name,
    MAX(evaluation_group) AS evaluation_group,
    SUM(CASE
          WHEN condition_status_code = 1                    -- forestland filter
          THEN adj_acres
          ELSE 0 END) AS forest_acres,
    SUM(CASE                                               -- timberland filter
          WHEN condition_status_code = 1
               AND reserved_status_code = 0
               AND site_productivity_class_code BETWEEN 1 AND 6
          THEN adj_acres
          ELSE 0 END) AS timber_acres
  FROM cond_with_acres
  GROUP BY state_code
),
top_forest AS (                             -- 6. top state by forestland acres
  SELECT *
  FROM (
    SELECT *, ROW_NUMBER() OVER (ORDER BY forest_acres DESC) AS rn
    FROM sums
  )
  WHERE rn = 1
),
top_timber AS (                             -- 7. top state by timberland acres
  SELECT *
  FROM (
    SELECT *, ROW_NUMBER() OVER (ORDER BY timber_acres DESC) AS rn
    FROM sums
  )
  WHERE rn = 1
)
-- 8. final output
SELECT
  'FORESTLAND'      AS category,
  state_code,
  evaluation_group,
  state_name,
  forest_acres      AS total_acres
FROM top_forest

UNION ALL

SELECT
  'TIMBERLAND'      AS category,
  state_code,
  evaluation_group,
  state_name,
  timber_acres      AS total_acres
FROM top_timber;