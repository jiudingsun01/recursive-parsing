WITH tract17 AS (   -- 2017 tract-level data with adjusted non-labor-force values
    SELECT
        SUBSTR("geo_id",1,2)                                            AS state_fips ,
        GREATEST( COALESCE("unemployed_pop",0)
                + COALESCE("not_in_labor_force",0)
                - COALESCE("group_quarters",0) , 0)                     AS adjusted_nlf ,
        GREATEST( COALESCE("unemployed_pop",0)
                + COALESCE("not_in_labor_force",0)
                - COALESCE("group_quarters",0) , 0)
        / NULLIF("total_pop",0)                                         AS prop_adj_nlf_to_pop
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."CENSUSTRACT_2017_5YR"
),

adj_state_17 AS (   -- aggregate 2017 adjusted non-labor-force stats by state
    SELECT
        state_fips ,
        SUM(adjusted_nlf)                           AS total_adj_nlf ,
        AVG(prop_adj_nlf_to_pop)                    AS avg_adj_prop
    FROM tract17
    GROUP BY state_fips
),

-- 2015 & 2018 tract-level median incomes joined to compute per-tract change
income_diff AS (
    SELECT
        SUBSTR(t15."geo_id",1,2)                    AS state_fips ,
        t18."median_income" - t15."median_income"   AS income_change
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."CENSUSTRACT_2015_5YR" t15
    JOIN CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."CENSUSTRACT_2018_5YR" t18
          ON t15."geo_id" = t18."geo_id"
    WHERE t15."median_income" IS NOT NULL
      AND t18."median_income" IS NOT NULL
),

income_state AS (   -- aggregate income change by state
    SELECT
        state_fips ,
        SUM(income_change)                          AS total_income_change
    FROM income_diff
    GROUP BY state_fips
),

-- combine 2017 adjusted non-labor-force stats with income changes
state_metrics AS (
    SELECT
        a.state_fips ,
        i.total_income_change ,
        a.total_adj_nlf ,
        a.avg_adj_prop
    FROM adj_state_17 a
    JOIN income_state i
      ON a.state_fips = i.state_fips
)

-- final selection of top-3 states with smallest adjusted non-labor-force totals
SELECT
    s."state"                                       AS state_abbreviation ,
    m.total_income_change ,
    m.total_adj_nlf ,
    m.avg_adj_prop
FROM state_metrics m
JOIN CENSUS_BUREAU_ACS_2.GEO_US_BOUNDARIES."STATES" s
  ON s."state_fips_code" = m.state_fips
ORDER BY m.total_adj_nlf ASC
LIMIT 3;