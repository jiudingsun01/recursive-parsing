-- Which state has the greatest number of acres of (1) timberland and (2) forestland
-- when only the most-recent EXPCURR evaluation group for each state is considered?
WITH latest_eval AS (
  -- pick the newest evaluation_group (by creation date, break ties with largest id)
  SELECT
    state_code,
    evaluation_group
  FROM (
    SELECT
      state_code,
      evaluation_group,
      pop_evaluation_group_created_date,
      ROW_NUMBER() OVER (PARTITION BY state_code
                         ORDER BY pop_evaluation_group_created_date DESC NULLS LAST,
                                  evaluation_group DESC) AS rn
    FROM `bigquery-public-data.usfs_fia.population`
    WHERE evaluation_type = 'EXPCURR'
  )
  WHERE rn = 1
),
-- keep population rows that belong to those “latest” evaluation groups
pop_latest AS (
  SELECT
    p.plot_sequence_number,
    p.state_code,
    p.evaluation_group,
    p.expansion_factor,
    p.adjustment_factor_for_the_macroplot AS adj_macr,
    p.adjustment_factor_for_the_subplot   AS adj_subp
  FROM `bigquery-public-data.usfs_fia.population` AS p
  JOIN latest_eval le
    ON p.state_code = le.state_code
   AND p.evaluation_group = le.evaluation_group
),
-- join to condition records that sit on those plots
pop_cond AS (
  SELECT
    pl.state_code,
    pl.evaluation_group,
    c.state_code_name,
    c.condition_status_code,
    c.reserved_status_code,
    c.site_productivity_class_code,
    c.proportion_basis,
    c.macroplot_proportion_unadjusted,
    c.subplot_proportion_unadjusted,
    pl.expansion_factor,
    pl.adj_macr,
    pl.adj_subp
  FROM pop_latest   AS pl
  JOIN `bigquery-public-data.usfs_fia.condition` AS c
    ON pl.plot_sequence_number = c.plot_sequence_number
),
-- convert each qualifying condition to acres using appropriate proportion basis
acres_calc AS (
  SELECT
    *,
    CASE
      WHEN proportion_basis = 'MACR'
        THEN expansion_factor
             * IFNULL(macroplot_proportion_unadjusted,0)
             * (CASE WHEN adj_macr  > 0 THEN adj_macr  ELSE 1 END)
      WHEN proportion_basis = 'SUBP'
        THEN expansion_factor
             * IFNULL(subplot_proportion_unadjusted,0)
             * (CASE WHEN adj_subp > 0 THEN adj_subp ELSE 1 END)
      ELSE 0
    END AS adj_acres
  FROM pop_cond
),
-- aggregate by state for timberland (TL) and forestland (FL)
tl_state AS (
  SELECT
    state_code,
    evaluation_group,
    ANY_VALUE(state_code_name) AS state_name,
    SUM(adj_acres)             AS total_acres
  FROM acres_calc
  WHERE condition_status_code = 1          -- forest land
    AND reserved_status_code   = 0         -- not reserved
    AND site_productivity_class_code BETWEEN 1 AND 6
  GROUP BY state_code, evaluation_group
),
fl_state AS (
  SELECT
    state_code,
    evaluation_group,
    ANY_VALUE(state_code_name) AS state_name,
    SUM(adj_acres)             AS total_acres
  FROM acres_calc
  WHERE condition_status_code = 1          -- forest land
  GROUP BY state_code, evaluation_group
),
-- pick the max-acre state in each category
tl_top AS (
  SELECT *
  FROM (
    SELECT t.*, ROW_NUMBER() OVER (ORDER BY total_acres DESC) AS rn
    FROM tl_state AS t
  )
  WHERE rn = 1
),
fl_top AS (
  SELECT *
  FROM (
    SELECT f.*, ROW_NUMBER() OVER (ORDER BY total_acres DESC) AS rn
    FROM fl_state AS f
  )
  WHERE rn = 1
)

-- final result
SELECT 'Timberland' AS category,
       state_code,
       evaluation_group,
       state_name,
       total_acres
FROM tl_top

UNION ALL

SELECT 'Forestland' AS category,
       state_code,
       evaluation_group,
       state_name,
       total_acres
FROM fl_top;