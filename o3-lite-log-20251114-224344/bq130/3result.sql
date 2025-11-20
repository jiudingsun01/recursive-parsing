WITH
-- 1.  Daily new‐case counts for every state (Mar 1–May 31 2020)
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
    IFNULL(new_cases, confirmed_cases) AS new_cases          -- first day per state
  FROM state_daily
),

-- 2.  Top-five states by new cases for each day
daily_top_states AS (
  SELECT *
  FROM (
    SELECT
      date,
      state_name,
      new_cases,
      ROW_NUMBER() OVER (PARTITION BY date ORDER BY new_cases DESC) AS rn
    FROM state_daily_clean
  )
  WHERE rn <= 5
),

-- 3.  How often each state appears in a daily top-five list
state_frequency AS (
  SELECT
    state_name,
    COUNT(*) AS appearances
  FROM daily_top_states
  GROUP BY state_name
),
ranked_states AS (
  SELECT
    state_name,
    appearances,
    DENSE_RANK() OVER (ORDER BY appearances DESC) AS state_rank
  FROM state_frequency
  ORDER BY state_rank                                                    -- for readability
),

-- 4.  Identify the state that ranks 4th overall
fourth_state AS (
  SELECT state_name
  FROM ranked_states
  WHERE state_rank = 4
  LIMIT 1
),

-- 5.  Daily new-case counts for every county inside that 4th-ranked state
county_daily AS (
  SELECT
    c.date,
    c.state_name,
    c.county,
    c.county_fips_code,
    c.confirmed_cases,
    c.confirmed_cases
      - LAG(c.confirmed_cases) OVER (PARTITION BY c.county_fips_code ORDER BY c.date) AS new_cases
  FROM `bigquery-public-data.covid19_nyt.us_counties` AS c
  JOIN fourth_state AS fs
    ON c.state_name = fs.state_name
  WHERE c.date BETWEEN '2020-03-01' AND '2020-05-31'
),
county_daily_clean AS (
  SELECT
    date,
    state_name,
    county,
    county_fips_code,
    IFNULL(new_cases, confirmed_cases) AS new_cases            -- first day per county
  FROM county_daily
),

-- 6.  Top-five counties (within the 4th-ranked state) by new cases each day
daily_top_counties AS (
  SELECT *
  FROM (
    SELECT
      date,
      county,
      county_fips_code,
      new_cases,
      ROW_NUMBER() OVER (PARTITION BY date ORDER BY new_cases DESC) AS rn
    FROM county_daily_clean
  )
  WHERE rn <= 5
),

-- 7.  Frequency with which each county appears in a daily top-five list
county_frequency AS (
  SELECT
    county,
    county_fips_code,
    COUNT(*) AS appearances
  FROM daily_top_counties
  GROUP BY county, county_fips_code
  ORDER BY appearances DESC
  LIMIT 5
)

-- 8.  Produce two blocks of results in one result set
SELECT
  'state_ranking'                     AS category,
  state_name                          AS name,
  appearances
FROM ranked_states

UNION ALL

SELECT
  'county_ranking_for_4th_state'      AS category,
  county                              AS name,
  appearances
FROM county_frequency;