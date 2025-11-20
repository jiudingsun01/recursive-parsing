/* ----------------------------------------------------------------------
   1)  Rank states by how often (Mar-May 2020) they appear in the DAILY
       Top-5 for NEW confirmed COVID-19 cases.
   2)  Find the state that ranks 4-th in that list.
   3)  For that state only, rank its counties by how often they appear in
       the NATIONAL DAILY Top-5 for NEW confirmed cases during the same
       period and return the Top-5 such counties.
   4)  Output:
        – All states with their overall rank & appearance counts
        – Followed by the Top-5 counties for the 4-th ranked state
------------------------------------------------------------------------ */

WITH
/* ----------  DAILY NEW CASES BY STATE -------------------------------- */
state_daily AS (
  SELECT
    date,
    state_name,
    confirmed_cases
      - LAG(confirmed_cases) OVER (PARTITION BY state_name ORDER BY date) 
        AS new_cases
  FROM `bigquery-public-data.covid19_nyt.us_states`
  WHERE date BETWEEN '2020-03-01' AND '2020-05-31'
),

state_top5_daily AS (
  SELECT
    date,
    state_name,
    new_cases,
    RANK() OVER (PARTITION BY date ORDER BY new_cases DESC) AS rnk
  FROM state_daily
  WHERE new_cases IS NOT NULL
),

state_frequency AS (
  SELECT
    state_name,
    COUNTIF(rnk <= 5) AS appearances_in_daily_top5
  FROM state_top5_daily
  GROUP BY state_name
),

state_ranked AS (
  SELECT
    state_name,
    appearances_in_daily_top5,
    ROW_NUMBER() OVER (ORDER BY appearances_in_daily_top5 DESC, state_name) 
      AS state_rank
  FROM state_frequency
),

/* ----------  IDENTIFY THE 4-TH RANKED STATE -------------------------- */
fourth_state AS (
  SELECT state_name
  FROM   state_ranked
  WHERE  state_rank = 4
),

/* ----------  DAILY NEW CASES BY COUNTY ------------------------------- */
county_daily AS (
  SELECT
    date,
    county_fips_code,
    county,
    state_name,
    confirmed_cases
      - LAG(confirmed_cases) OVER (PARTITION BY county_fips_code 
                                   ORDER BY date) AS new_cases
  FROM `bigquery-public-data.covid19_nyt.us_counties`
  WHERE date BETWEEN '2020-03-01' AND '2020-05-31'
),

county_top5_daily AS (
  SELECT
    date,
    county,
    state_name,
    new_cases,
    RANK() OVER (PARTITION BY date ORDER BY new_cases DESC) AS rnk
  FROM county_daily
  WHERE new_cases IS NOT NULL
),

county_frequency AS (
  SELECT
    county,
    state_name,
    COUNTIF(rnk <= 5) AS appearances_in_daily_top5
  FROM county_top5_daily
  GROUP BY county, state_name
),

target_state_counties AS (
  SELECT
    county,
    appearances_in_daily_top5
  FROM county_frequency
  WHERE state_name = (SELECT state_name FROM fourth_state)
),

county_ranked AS (
  SELECT
    county,
    appearances_in_daily_top5,
    ROW_NUMBER() OVER (ORDER BY appearances_in_daily_top5 DESC, county) 
      AS county_rank
  FROM target_state_counties
  WHERE appearances_in_daily_top5 > 0
)

/* ----------  FINAL OUTPUT ------------------------------------------- */
SELECT
  'STATE_RANKING'               AS section,
  state_rank                    AS rank_position,
  state_name                    AS region,
  appearances_in_daily_top5     AS times_in_daily_top5
FROM state_ranked

UNION ALL

SELECT
  CONCAT('COUNTY_RANKING_IN_', (SELECT state_name FROM fourth_state))
                                 AS section,
  county_rank                   AS rank_position,
  county                        AS region,
  appearances_in_daily_top5     AS times_in_daily_top5
FROM county_ranked
WHERE county_rank <= 5

ORDER BY section, rank_position;