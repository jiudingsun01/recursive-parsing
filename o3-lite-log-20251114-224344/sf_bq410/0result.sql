WITH tract_2017 AS (   -- 2017 tract–level labour-force variables
    SELECT
        "geo_id",
        "total_pop",
        COALESCE("unemployed_pop",0)                           AS unemployed_pop,
        COALESCE("not_in_labor_force",0)                       AS not_in_labor_force,
        COALESCE("group_quarters",0)                           AS group_quarters,
        GREATEST(
            COALESCE("unemployed_pop",0) + 
            COALESCE("not_in_labor_force",0) - 
            COALESCE("group_quarters",0)
        ,0)                                                    AS adjusted_nlf
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."CENSUSTRACT_2017_5YR"
),
ratio_2017 AS (          -- add tract-level proportion
    SELECT
        t.*,
        CASE WHEN t."total_pop" > 0 
             THEN t.adjusted_nlf / t."total_pop" 
        END                                                   AS nlf_ratio
    FROM tract_2017 t
),
income_2015 AS (         -- 2015 tract median income
    SELECT "geo_id",
           "median_income" AS median_income_2015
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."CENSUSTRACT_2015_5YR"
),
income_2018 AS (         -- 2018 tract median income
    SELECT "geo_id",
           "median_income" AS median_income_2018
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."CENSUSTRACT_2018_5YR"
),
income_diff AS (         -- income change 2018 – 2015
    SELECT 
        i18."geo_id",
        (i18.median_income_2018 - i15.median_income_2015) AS income_change
    FROM income_2015 i15
    JOIN income_2018 i18
          ON i15."geo_id" = i18."geo_id"
    WHERE i15.median_income_2015 IS NOT NULL
      AND i18.median_income_2018 IS NOT NULL
),
combined AS (            -- merge labour-force + income change, keep state FIPS
    SELECT
        r."geo_id",
        SUBSTR(r."geo_id",1,2)       AS state_fips,
        r.adjusted_nlf,
        r."total_pop",
        r.nlf_ratio,
        d.income_change
    FROM ratio_2017  r
    JOIN income_diff d
          ON r."geo_id" = d."geo_id"
)
SELECT
    s."state"                                            AS state_abbreviation,
    SUM(c.income_change)                                 AS total_median_income_change_2015_2018,
    SUM(c.adjusted_nlf)                                  AS total_adjusted_non_labor_force,
    AVG(c.nlf_ratio)                                     AS avg_adjusted_non_labor_force_proportion
FROM combined c
JOIN CENSUS_BUREAU_ACS_2.GEO_US_BOUNDARIES."STATES" s
     ON SUBSTR(c."geo_id",1,2) = s."state_fips_code"
GROUP BY s."state"
ORDER BY total_adjusted_non_labor_force ASC
LIMIT 3;