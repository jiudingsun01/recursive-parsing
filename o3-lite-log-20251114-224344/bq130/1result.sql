-- 1)  Count, for every day from 2020-03-01 through 2020-05-31, the five states
--     with the largest positive day-over-day increases in confirmed cases.
-- 2)  Rank states by how many times they appear in those daily Top-5 lists.
-- 3)  Take the state that ranks 4th overall and, within that state, repeat the
--     procedure at county level: for each day find that state’s five counties
--     with the biggest daily increases, count each county’s appearances, and
--     return the Top-5 counties by that count.

WITH
/* ----------  STATE-LEVEL ANALYSIS  ---------- */
state_daily AS (   -- daily increase in confirmed cases for each state
  SELECT
    date,
    state_name,
    confirmed_cases
           - LAG(confirmed_cases) OVER (PARTITION BY state_name ORDER BY date)
           AS new_cases
  FROM `bigquery-public-data.covid19_nyt.us_states`
  WHERE date BETWEEN '2020-03-01' AND '2020-05-31'
),
state_top5_daily AS (   -- top-5 states by daily increase, per day
  SELECT
    date,
    state_name,
    new_cases,
    RANK() OVER (PARTITION BY date ORDER BY new_cases DESC) AS rnk
  FROM state_daily
  WHERE new_cases IS NOT NULL
),
state_top5_filtered AS (
  SELECT date, state_name
  FROM state_top5_daily
  WHERE rnk <= 5
),
state_frequency AS (    -- how often each state appears in daily top-5 lists
  SELECT
    state_name,
    COUNT(*) AS top5_appearances
  FROM state_top5_filtered
  GROUP BY state_name
  ORDER BY top5_appearances DESC, state_name
),
/* identify the 4th-ranked state (0-based OFFSET 3) */
fourth_state AS (
  SELECT state_name
  FROM state_frequency
  ORDER BY top5_appearances DESC, state_name
  LIMIT 1 OFFSET 3
),

/* ----------  COUNTY-LEVEL ANALYSIS FOR 4th STATE  ---------- */
county_daily AS (   -- daily increase per county in the 4th-ranked state
  SELECT
    c.date,
    c.county,
    c.county_fips_code,
    c.state_name,
    c.confirmed_cases
           - LAG(c.confirmed_cases) OVER (PARTITION BY c.county_fips_code ORDER BY c.date)
           AS new_cases
  FROM `bigquery-public-data.covid19_nyt.us_counties` AS c
  JOIN fourth_state AS fs
    ON c.state_name = fs.state_name
  WHERE c.date BETWEEN '2020-03-01' AND '2020-05-31'
),
county_top5_daily AS (  -- that state’s top-5 counties by daily increase, per day
  SELECT
    date,
    county,
    county_fips_code,
    new_cases,
    RANK() OVER (PARTITION BY date ORDER BY new_cases DESC) AS rnk
  FROM county_daily
  WHERE new_cases IS NOT NULL
),
county_top5_filtered AS (
  SELECT date, county, county_fips_code
  FROM county_top5_daily
  WHERE rnk <= 5
),
county_frequency AS (   -- how often each county appears in those daily top-5 lists
  SELECT
    county,
    county_fips_code,
    COUNT(*) AS top5_appearances
  FROM county_top5_filtered
  GROUP BY county, county_fips_code
  ORDER BY top5_appearances DESC, county
  LIMIT 5
)

/* ----------  FINAL OUTPUT  ---------- */
SELECT
  'State Ranking (Mar-May 2020)' AS category,
  state_name                             AS name,
  top5_appearances
FROM state_frequency

UNION ALL

SELECT
  CONCAT('Top Counties in ', (SELECT state_name FROM fourth_state))
                                           AS category,
  CONCAT(county, ' County (', county_fips_code, ')')  AS name,
  top5_appearances
FROM county_frequency

ORDER BY category, top5_appearances DESC, name;