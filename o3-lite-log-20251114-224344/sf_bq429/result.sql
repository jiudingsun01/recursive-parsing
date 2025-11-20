WITH inc2015 AS (   -- ZIP-code median income for 2015
    SELECT
        SUBSTR("geo_id", 1, 2)                    AS state_id ,
        CAST("median_income" AS FLOAT)            AS income_2015 ,
        "geo_id"
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."ZIP_CODES_2015_5YR"
    WHERE "median_income" IS NOT NULL
      AND "median_income" <> -666666666
),  
inc2018 AS (        -- ZIP-code median income for 2018
    SELECT
        SUBSTR("geo_id", 1, 2)                    AS state_id ,
        CAST("median_income" AS FLOAT)            AS income_2018 ,
        "geo_id"
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."ZIP_CODES_2018_5YR"
    WHERE "median_income" IS NOT NULL
      AND "median_income" <> -666666666
),  
income_diff AS (    -- difference per ZIP
    SELECT
        i18.state_id ,
        i18."geo_id" ,
        (i18.income_2018 - i15.income_2015)       AS income_diff
    FROM inc2018 i18
    JOIN inc2015 i15
      ON i18."geo_id" = i15."geo_id"
),  
state_income_diff AS (   -- average ZIP-level income change per state
    SELECT
        state_id ,
        AVG(income_diff)                          AS avg_income_diff
    FROM income_diff
    GROUP BY state_id
),  
vulnerable_2017 AS (     -- vulnerable employees per ZIP in 2017
    SELECT
        SUBSTR("geo_id", 1, 2)                                                    AS state_id ,
        COALESCE("employed_wholesale_trade", 0) * 0.38423645320197042  +
        COALESCE("employed_construction",     0) * 0.48071410777129553  +
        COALESCE("employed_arts_entertainment_recreation_accommodation_food", 0)
                                                    * 0.89455676291236841  +
        COALESCE("employed_information",      0) * 0.31315240083507306  +
        COALESCE("employed_retail_trade",     0) * 0.51                 AS vulnerable_employees
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."ZIP_CODES_2017_5YR"
),  
state_vulnerable AS (    -- average vulnerable employees per state
    SELECT
        state_id ,
        AVG(vulnerable_employees)                AS avg_vulnerable_employees_2017
    FROM vulnerable_2017
    GROUP BY state_id
),  
combined AS (            -- combine results
    SELECT
        d.state_id ,
        d.avg_income_diff ,
        v.avg_vulnerable_employees_2017
    FROM state_income_diff d
    JOIN state_vulnerable v
      ON d.state_id = v.state_id
)
SELECT
    state_id                                   AS "STATE_FIPS" ,
    ROUND(avg_income_diff, 4)                  AS "AVG_MEDIAN_INCOME_DIFF_2015_2018" ,
    ROUND(avg_vulnerable_employees_2017, 4)    AS "AVG_VULNERABLE_EMPLOYEES_2017"
FROM combined
ORDER BY avg_income_diff DESC
LIMIT 5;