WITH tract_2017 AS (
    -- 1.  2017 tract-level data with adjusted non-labor force
    SELECT
        "geo_id",
        COALESCE("unemployed_pop",0) + COALESCE("not_in_labor_force",0) - COALESCE("group_quarters",0)  AS raw_adj_nlf,
        "total_pop"
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."CENSUSTRACT_2017_5YR"
),
adjusted_2017 AS (
    SELECT
        "geo_id",
        CASE 
            WHEN raw_adj_nlf < 0 THEN 0 
            ELSE raw_adj_nlf 
        END                                               AS adj_nlf,
        "total_pop"
    FROM tract_2017
),
income_2015 AS (
    SELECT 
        "geo_id",
        "median_income"                                   AS mi_2015
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."CENSUSTRACT_2015_5YR"
),
income_2018 AS (
    SELECT 
        "geo_id",
        "median_income"                                   AS mi_2018
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."CENSUSTRACT_2018_5YR"
),
-- 2.  Combine 2017 adjusted NLF with 2015 & 2018 median-income, compute income change
combined AS (
    SELECT
        a."geo_id",
        a.adj_nlf,
        a."total_pop",
        i18.mi_2018,
        i15.mi_2015,
        (i18.mi_2018 - i15.mi_2015)                      AS income_diff,
        SUBSTR(a."geo_id",1,2)                           AS state_fips
    FROM adjusted_2017  a
    LEFT JOIN income_2015 i15 ON a."geo_id" = i15."geo_id"
    LEFT JOIN income_2018 i18 ON a."geo_id" = i18."geo_id"
    WHERE i15.mi_2015 IS NOT NULL      -- keep only tracts with both incomes
      AND i18.mi_2018 IS NOT NULL
      AND a."total_pop" IS NOT NULL
      AND a."total_pop" > 0
),
-- 3.  Aggregate to state level
state_agg AS (
    SELECT
        state_fips,
        SUM(income_diff)                                 AS total_median_income_change,
        SUM(adj_nlf)                                     AS total_adjusted_nlf,
        AVG(adj_nlf / "total_pop")                       AS avg_adjusted_nlf_ratio
    FROM combined
    GROUP BY state_fips
)
-- 4.  Join to state abbreviation table and fetch top 3 states with smallest adjusted NLF
SELECT
    s."state"                                            AS state_abbreviation,
    ROUND(sa.total_median_income_change,4)               AS total_median_income_change_2015_2018,
    ROUND(sa.total_adjusted_nlf,4)                       AS total_adjusted_non_labor_force,
    ROUND(sa.avg_adjusted_nlf_ratio,4)                   AS avg_adjusted_non_labor_force_ratio
FROM state_agg            sa
JOIN CENSUS_BUREAU_ACS_2.GEO_US_BOUNDARIES."STATES"  s
      ON s."state_fips_code" = sa.state_fips
ORDER BY sa.total_adjusted_nlf ASC
LIMIT 3;