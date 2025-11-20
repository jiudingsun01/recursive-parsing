-- 1) Find the daily top-5 states by new cases (Mar 1 – May 31 2020)
-- 2) Rank states by how many times they appear in those daily top-5 lists
-- 3) Take the state that ranks 4th overall
-- 4) For that state, find its counties that appear in the nation-wide daily county top-5 lists,
--    count their appearances, and return the state’s top-5 counties by that count
-- 5) Return one result set that shows the full state ranking,
--    followed by the top-5 counties for the 4th–ranked state
WITH
/* ----------  STATE–LEVEL ANALYSIS  ---------- */
state_daily AS (
  SELECT
    date,
    state_name,
    confirmed_cases,
    confirmed_cases
      - LAG(confirmed_cases) OVER (PARTITION BY state_name ORDER BY date) AS new_cases
  FROM `bigquery-public-data.covid19_nyt.us_states`
  WHERE date BETWEEN '2020-03-01' AND '2020-05-31'
),
state_daily_clean AS (
  SELECT
    date,
    state_name,
    IFNULL(new_cases, 0) AS new_cases
  FROM state_daily
),
daily_top_states AS (
  SELECT
    date,
    state_name,
    new_cases
  FROM (
    SELECT
      *,
      ROW_NUMBER() OVER (PARTITION BY date ORDER BY new_cases DESC, state_name) AS rn
    FROM state_daily_clean
  )
  WHERE rn <= 5           -- keep the daily top-5 states
),
state_frequency AS (
  SELECT
    state_name,
    COUNT(*) AS appearances
  FROM daily_top_states
  GROUP BY state_name
),
state_ranked AS (
  SELECT
    state_name,
    appearances,
    DENSE_RANK() OVER (ORDER BY appearances DESC, state_name) AS state_rank
  FROM state_frequency
),
fourth_state AS (
  SELECT state_name
  FROM state_ranked
  WHERE state_rank = 4
  LIMIT 1                 -- in case of ties, pick one alphabetically first
),

/* ----------  COUNTY–LEVEL ANALYSIS  ---------- */
county_daily AS (
  SELECT
    date,
    county,
    state_name,
    county_fips_code,
    confirmed_cases,
    confirmed_cases
      - LAG(confirmed_cases) OVER (PARTITION BY county_fips_code ORDER BY date) AS new_cases
  FROM `bigquery-public-data.covid19_nyt.us_counties`
  WHERE date BETWEEN '2020-03-01' AND '2020-05-31'
),
county_daily_clean AS (
  SELECT
    date,
    county,
    state_name,
    county_fips_code,
    IFNULL(new_cases, 0) AS new_cases
  FROM county_daily
),
daily_top_counties AS (
  SELECT
    date,
    county,
    state_name,
    county_fips_code,
    new_cases
  FROM (
    SELECT
      *,
      ROW_NUMBER() OVER (PARTITION BY date ORDER BY new_cases DESC, state_name, county) AS rn
    FROM county_daily_clean
  )
  WHERE rn <= 5            -- keep the daily top-5 counties nationwide
),
fourth_state_counties AS (
  SELECT
    county,
    state_name,
    COUNT(*) AS appearances
  FROM daily_top_counties
  WHERE state_name IN (SELECT state_name FROM fourth_state)
  GROUP BY county, state_name
),
county_ranked AS (
  SELECT
    state_name,
    county,
    appearances,
    ROW_NUMBER() OVER (ORDER BY appearances DESC, county) AS county_rank
  FROM fourth_state_counties
)

/* ----------  FINAL OUTPUT  ---------- */
SELECT
  'state_ranking' AS category,
  state_name,
  appearances AS state_frequency,
  NULL AS county,
  NULL AS county_frequency
FROM state_ranked
UNION ALL
SELECT
  'top_counties_in_fourth_state' AS category,
  state_name,
  NULL AS state_frequency,
  county,
  appearances AS county_frequency
FROM county_ranked
WHERE county_rank <= 5
ORDER BY
  category,
  COALESCE(state_frequency, county_frequency) DESC,
  state_name,
  county;