WITH
-- 1.  Daily new cases by state
state_daily AS (
    SELECT
        state_name,
        date,
        confirmed_cases,
        confirmed_cases
        - LAG(confirmed_cases) OVER (PARTITION BY state_name ORDER BY date) AS new_cases
    FROM `bigquery-public-data.covid19_nyt.us_states`
    WHERE date BETWEEN '2020-03-01' AND '2020-05-31'
),
-- 2.  For each day, keep the five states with the largest increases
top5_states_per_day AS (
    SELECT
        date,
        state_name,
        new_cases,
        RANK() OVER (PARTITION BY date ORDER BY new_cases DESC) AS rnk
    FROM state_daily
    WHERE new_cases IS NOT NULL
),
-- 3.  Count how often each state appears in the daily top-five list
state_frequency AS (
    SELECT
        state_name,
        COUNTIF(rnk <= 5) AS appearances
    FROM top5_states_per_day
    GROUP BY state_name
),
-- 4.  Rank states by that frequency
state_ranking AS (
    SELECT
        state_name,
        appearances,
        DENSE_RANK() OVER (ORDER BY appearances DESC) AS overall_rank
    FROM state_frequency
),
-- 5.  Identify the state that ranks fourth overall
fourth_state AS (
    SELECT state_name
    FROM state_ranking
    WHERE overall_rank = 4
),
/* ------------------------------------------------------------------ */
/*  COUNTY-LEVEL ANALYSIS FOR THE FOURTH-RANKED STATE                 */
-- 6.  Daily new cases by county (nation-wide)
county_daily AS (
    SELECT
        state_name,
        county,
        county_fips_code,
        date,
        confirmed_cases,
        confirmed_cases
        - LAG(confirmed_cases) OVER (PARTITION BY county_fips_code ORDER BY date) AS new_cases
    FROM `bigquery-public-data.covid19_nyt.us_counties`
    WHERE date BETWEEN '2020-03-01' AND '2020-05-31'
),
-- 7.  For each day, keep the five counties with the largest increases
top5_counties_per_day AS (
    SELECT
        date,
        state_name,
        county,
        county_fips_code,
        new_cases,
        RANK() OVER (PARTITION BY date ORDER BY new_cases DESC) AS rnk
    FROM county_daily
    WHERE new_cases IS NOT NULL
),
-- 8.  Restrict to counties that belong to the fourth-ranked state
top5_counties_per_day_fourth_state AS (
    SELECT c.*
    FROM top5_counties_per_day AS c
    JOIN fourth_state AS s
      ON c.state_name = s.state_name
    WHERE rnk <= 5
),
-- 9.  Count how often each county from that state appears in the nation-wide daily top-five list
county_frequency AS (
    SELECT
        state_name,
        county,
        COUNT(*) AS appearances
    FROM top5_counties_per_day_fourth_state
    GROUP BY state_name, county
),
-- 10. Rank those counties
county_ranking AS (
    SELECT
        state_name,
        county,
        appearances,
        DENSE_RANK() OVER (ORDER BY appearances DESC) AS county_rank
    FROM county_frequency
)

-- -------------------------------------------------------------------
-- Final output:  state ranking (top 5)  +  county ranking (top 5 for 4th-ranked state)
SELECT
    'state' AS level,
    state_name,
    NULL  AS county,
    appearances,
    overall_rank AS rank
FROM state_ranking
WHERE overall_rank <= 5

UNION ALL

SELECT
    'county' AS level,
    state_name,
    county,
    appearances,
    county_rank AS rank
FROM county_ranking
WHERE county_rank <= 5

ORDER BY
    level,
    rank;