-- 1.  Calculate daily new cases (states & counties) for Mar-May 2020
-- 2.  Find each day’s Top-5 states by new cases and count how often every state appears
-- 3.  Keep the five most-frequent states (needed to know who is 4th)
-- 4.  Take the 4th-ranked state and, for the same period, count how often each of
--     its counties appears in the daily Top-5 (nation-wide) list of counties
-- 5.  Return one result set that first lists the Top-5 states (with their ranks)
--     followed by the Top-5 counties for the 4th-ranked state

WITH
-- ------------------------------------------------------------------
--  State-level daily new cases
state_daily AS (
  SELECT
    date,
    state_name,
    confirmed_cases,
    LAG(confirmed_cases) OVER (PARTITION BY state_name ORDER BY date) AS prev_cases
  FROM `bigquery-public-data.covid19_nyt.us_states`
  WHERE date BETWEEN '2020-03-01' AND '2020-05-31'
),
state_new_cases AS (
  SELECT
    date,
    state_name,
    confirmed_cases - prev_cases AS daily_new_cases
  FROM state_daily
  WHERE prev_cases IS NOT NULL           -- drop the first row of each state
),
--  Each day’s Top-5 states
state_top5_daily AS (
  SELECT *
  FROM (
    SELECT
      date,
      state_name,
      daily_new_cases,
      ROW_NUMBER() OVER (PARTITION BY date
                         ORDER BY daily_new_cases DESC, state_name) AS rn
    FROM state_new_cases
  )
  WHERE rn <= 5
),
--  How many times each state appeared in a daily Top-5
state_frequency AS (
  SELECT
    state_name,
    COUNT(*) AS appearances_in_daily_top5
  FROM state_top5_daily
  GROUP BY state_name
),
--  Rank states by that frequency
state_ranked AS (
  SELECT
    state_name,
    appearances_in_daily_top5,
    RANK() OVER (ORDER BY appearances_in_daily_top5 DESC, state_name) AS state_rank
  FROM state_frequency
),
--  Keep only overall Top-5 states (needed for the question)
state_ranked_top5 AS (
  SELECT *
  FROM state_ranked
  ORDER BY state_rank
  LIMIT 5
),
--  Identify the state that ranks 4th overall
target_state AS (
  SELECT state_name
  FROM state_ranked_top5
  WHERE state_rank = 4
),
-- ------------------------------------------------------------------
--  County-level daily new cases (nation-wide)
county_daily AS (
  SELECT
    c.date,
    c.state_name,
    c.county,
    c.county_fips_code,
    c.confirmed_cases,
    LAG(c.confirmed_cases) OVER (PARTITION BY c.county_fips_code ORDER BY c.date) AS prev_cases
  FROM `bigquery-public-data.covid19_nyt.us_counties` AS c
  WHERE c.date BETWEEN '2020-03-01' AND '2020-05-31'
),
county_new_cases AS (
  SELECT
    date,
    state_name,
    county,
    county_fips_code,
    confirmed_cases - prev_cases AS daily_new_cases
  FROM county_daily
  WHERE prev_cases IS NOT NULL
),
--  Each day’s Top-5 counties nation-wide
county_top5_daily AS (
  SELECT *
  FROM (
    SELECT
      date,
      state_name,
      county,
      county_fips_code,
      daily_new_cases,
      ROW_NUMBER() OVER (PARTITION BY date
                         ORDER BY daily_new_cases DESC, state_name, county) AS rn
    FROM county_new_cases
  )
  WHERE rn <= 5
),
--  Keep only Top-5-by-day counties that belong to the 4th-ranked state
target_state_county_top5 AS (
  SELECT
    ctd.date,
    ctd.county,
    ctd.county_fips_code
  FROM county_top5_daily AS ctd
  JOIN target_state AS ts
    ON ctd.state_name = ts.state_name
),
--  Count how often each county (within the target state) appears
county_frequency AS (
  SELECT
    county,
    county_fips_code,
    COUNT(*) AS appearances_in_daily_top5
  FROM target_state_county_top5
  GROUP BY county, county_fips_code
),
--  Take that state’s Top-5 counties by frequency
county_frequency_top5 AS (
  SELECT
    county,
    appearances_in_daily_top5,
    ROW_NUMBER() OVER (ORDER BY appearances_in_daily_top5 DESC, county) AS county_rank
  FROM county_frequency
  ORDER BY county_rank
  LIMIT 5
)

-- ------------------------------------------------------------------
--  Final combined output
SELECT
  'state' AS level,
  state_name            AS entity,
  appearances_in_daily_top5,
  state_rank            AS rank
FROM state_ranked_top5

UNION ALL

SELECT
  CONCAT('county_of_', (SELECT state_name FROM target_state)) AS level,
  county                 AS entity,
  appearances_in_daily_top5,
  county_rank            AS rank
FROM county_frequency_top5

ORDER BY
  level,
  rank;