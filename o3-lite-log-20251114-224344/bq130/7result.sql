WITH
/* ------------------------------------------------------------------
   1.  State-level daily new cases  (March 1 – May 31 2020)
------------------------------------------------------------------ */
state_daily AS (
  SELECT
    date,
    state_name,
    confirmed_cases,
    confirmed_cases
      - LAG(confirmed_cases) OVER (PARTITION BY state_name ORDER BY date) AS diff
  FROM `bigquery-public-data.covid19_nyt.us_states`
  WHERE date BETWEEN '2020-03-01' AND '2020-05-31'
),
state_daily_clean AS (
  SELECT
    date,
    state_name,
    COALESCE(diff, confirmed_cases) AS new_cases          -- first day per state
  FROM state_daily
),

/* ------------------------------------------------------------------
   2.  Top-five states by new cases for each day
------------------------------------------------------------------ */
state_top5_per_day AS (
  SELECT
    date,
    state_name,
    new_cases,
    ROW_NUMBER() OVER (PARTITION BY date ORDER BY new_cases DESC, state_name) AS rn
  FROM state_daily_clean
),
daily_top5_states AS (
  SELECT date, state_name
  FROM state_top5_per_day
  WHERE rn <= 5
),

/* ------------------------------------------------------------------
   3.  State appearance frequencies & overall ranking
------------------------------------------------------------------ */
state_frequency AS (
  SELECT state_name, COUNT(*) AS appearances
  FROM   daily_top5_states
  GROUP  BY state_name
),
state_ranking AS (
  SELECT
    state_name,
    appearances,
    ROW_NUMBER() OVER (ORDER BY appearances DESC, state_name) AS overall_rank
  FROM state_frequency
  QUALIFY overall_rank <= 5                       -- keep the top-5 states
),

/* ------------------------------------------------------------------
   4.  Identify the 4th-ranked state
------------------------------------------------------------------ */
fourth_state AS (
  SELECT state_name
  FROM   state_ranking
  WHERE  overall_rank = 4
),

/* ------------------------------------------------------------------
   5.  County-level daily new cases inside the 4th-ranked state
------------------------------------------------------------------ */
county_daily AS (
  SELECT
    c.date,
    c.state_name,
    c.county,
    c.confirmed_cases,
    c.confirmed_cases
      - LAG(c.confirmed_cases) OVER (PARTITION BY c.state_name, c.county ORDER BY c.date) AS diff
  FROM `bigquery-public-data.covid19_nyt.us_counties` AS c
  JOIN fourth_state f
    ON c.state_name = f.state_name
  WHERE c.date BETWEEN '2020-03-01' AND '2020-05-31'
),
county_daily_clean AS (
  SELECT
    date,
    county,
    state_name,
    COALESCE(diff, confirmed_cases) AS new_cases
  FROM county_daily
),

/* ------------------------------------------------------------------
   6.  Top-five counties (within the state) by new cases for each day
------------------------------------------------------------------ */
county_top5_per_day AS (
  SELECT
    date,
    county,
    new_cases,
    ROW_NUMBER() OVER (PARTITION BY date ORDER BY new_cases DESC, county) AS rn
  FROM county_daily_clean
),
daily_top5_counties AS (
  SELECT date, county
  FROM   county_top5_per_day
  WHERE  rn <= 5
),

/* ------------------------------------------------------------------
   7.  County appearance frequencies & ranking (top 5)
------------------------------------------------------------------ */
county_frequency AS (
  SELECT county, COUNT(*) AS appearances
  FROM   daily_top5_counties
  GROUP  BY county
),
county_ranking AS (
  SELECT
    county,
    appearances,
    ROW_NUMBER() OVER (ORDER BY appearances DESC, county) AS overall_rank
  FROM   county_frequency
  QUALIFY overall_rank <= 5
)

/* ------------------------------------------------------------------
   8.  Final combined result
------------------------------------------------------------------ */
SELECT
  'state'            AS level,
  state_name         AS name,
  overall_rank       AS rank,
  appearances
FROM state_ranking

UNION ALL

SELECT
  CONCAT('county (', (SELECT state_name FROM fourth_state), ')') AS level,
  county              AS name,
  overall_rank        AS rank,
  appearances
FROM county_ranking

ORDER BY level, rank;