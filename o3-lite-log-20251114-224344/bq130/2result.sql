WITH -- 1)  Daily new cases for every state
state_daily AS (
  SELECT
    date,
    state_name,
    COALESCE(confirmed_cases 
             - LAG(confirmed_cases) OVER (PARTITION BY state_name ORDER BY date),
             confirmed_cases)        AS new_cases
  FROM `bigquery-public-data.covid19_nyt.us_states`
  WHERE date BETWEEN '2020-03-01' AND '2020-05-31'
),  

-- 2)  For each day, keep the five states with the largest increases
state_top5_each_day AS (
  SELECT
    date,
    state_name,
    ROW_NUMBER() OVER (PARTITION BY date ORDER BY new_cases DESC) AS rn
  FROM state_daily
)
, state_freq AS (        -- how often every state is in the daily Top-5 list
  SELECT
    state_name,
    COUNT(*) AS appearances
  FROM state_top5_each_day
  WHERE rn <= 5
  GROUP BY state_name
), state_ranked AS (     -- rank states by frequency
  SELECT
    state_name,
    appearances,
    DENSE_RANK() OVER (ORDER BY appearances DESC) AS state_rank
  FROM state_freq
),

-- 3)  Identify the state that ranks 4th overall
rank4_state AS (
  SELECT state_name
  FROM   state_ranked
  WHERE  state_rank = 4
  LIMIT 1
),

-- 4)  Daily new cases for every county in that state
county_daily AS (
  SELECT
    c.date,
    c.county,
    c.county_fips_code,
    c.state_name,
    COALESCE(c.confirmed_cases 
             - LAG(c.confirmed_cases) OVER (PARTITION BY c.county_fips_code ORDER BY c.date),
             c.confirmed_cases)                      AS new_cases
  FROM `bigquery-public-data.covid19_nyt.us_counties` AS c
  JOIN rank4_state r
    ON c.state_name = r.state_name
  WHERE c.date BETWEEN '2020-03-01' AND '2020-05-31'
),

-- 5)  For that state, keep (per day) the five counties with the largest increases
county_top5_each_day AS (
  SELECT
    date,
    county,
    county_fips_code,
    ROW_NUMBER() OVER (PARTITION BY date ORDER BY new_cases DESC) AS rn
  FROM county_daily
),
county_freq AS (         -- how often each county is in the daily Top-5 list
  SELECT
    county,
    county_fips_code,
    COUNT(*) AS appearances
  FROM county_top5_each_day
  WHERE rn <= 5
  GROUP BY county, county_fips_code
  ORDER BY appearances DESC
  LIMIT 5
)

-- 6)  Final output:
SELECT
  'state' AS level,
  state_rank     AS rank,
  state_name     AS name,
  appearances
FROM state_ranked

UNION ALL

SELECT
  'county_in_rank4_state' AS level,
  ROW_NUMBER() OVER (ORDER BY appearances DESC, county) AS rank,
  county                 AS name,
  appearances
FROM county_freq

ORDER BY level, rank;