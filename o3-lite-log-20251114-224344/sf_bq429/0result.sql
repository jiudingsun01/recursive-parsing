WITH
/*-------------------------------------------------------
1.  Median household income for 2015 ZIP‐code-level ACS
-------------------------------------------------------*/
income_2015 AS (
    SELECT
        SUBSTR("geo_id",1,2)                    AS state_fips ,
        "geo_id"                                AS zip5 ,
        CAST("median_income" AS DOUBLE)         AS median_income_2015
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."ZIP_CODES_2015_5YR"
    WHERE "median_income" IS NOT NULL
      AND "median_income" <> -666666666
),
/*-------------------------------------------------------
2.  Median household income for 2018 ZIP‐code-level ACS
-------------------------------------------------------*/
income_2018 AS (
    SELECT
        SUBSTR("geo_id",1,2)                    AS state_fips ,
        "geo_id"                                AS zip5 ,
        CAST("median_income" AS DOUBLE)         AS median_income_2018
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."ZIP_CODES_2018_5YR"
    WHERE "median_income" IS NOT NULL
      AND "median_income" <> -666666666
),
/*-------------------------------------------------------
3.  Difference in median income (2018 – 2015) per ZIP
-------------------------------------------------------*/
zip_income_diff AS (
    SELECT
        p.state_fips ,
        (e.median_income_2018 - p.median_income_2015) AS income_diff
    FROM income_2015 p
    INNER JOIN income_2018 e
            ON p.zip5 = e.zip5
),
/*-------------------------------------------------------
4.  Average income-difference per state
-------------------------------------------------------*/
state_income_diff AS (
    SELECT
        state_fips ,
        AVG(income_diff) AS avg_income_diff_2015_2018
    FROM zip_income_diff
    GROUP BY state_fips
),
/*-------------------------------------------------------
5.  2017 weighted vulnerable-employee count per ZIP
-------------------------------------------------------*/
zip_vulnerable_2017 AS (
    SELECT
        SUBSTR("geo_id",1,2)                                         AS state_fips ,
        COALESCE("employed_wholesale_trade",0)  * 0.38423645320197042 +
        COALESCE("employed_construction",0)      * 0.48071410777129553 +
        COALESCE("employed_arts_entertainment_recreation_accommodation_food",0)
                                               * 0.89455676291236841 +
        COALESCE("employed_information",0)       * 0.31315240083507306 +
        COALESCE("employed_retail_trade",0)      * 0.51               AS vulnerable_emp_2017
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."ZIP_CODES_2017_5YR"
),
/*-------------------------------------------------------
6.  Average vulnerable employees per state (2017)
-------------------------------------------------------*/
state_vulnerable_2017 AS (
    SELECT
        state_fips ,
        AVG(vulnerable_emp_2017) AS avg_vulnerable_employees_2017
    FROM zip_vulnerable_2017
    GROUP BY state_fips
),
/*-------------------------------------------------------
7.  Combine income-difference & vulnerability
-------------------------------------------------------*/
state_combined AS (
    SELECT
        d.state_fips ,
        d.avg_income_diff_2015_2018 ,
        v.avg_vulnerable_employees_2017
    FROM state_income_diff d
    JOIN state_vulnerable_2017 v
      ON d.state_fips = v.state_fips
)
/*-------------------------------------------------------
8.  Return top 5 states by greatest avg income increase
-------------------------------------------------------*/
SELECT
    state_fips                                   AS "STATE_FIPS",
    ROUND(avg_income_diff_2015_2018, 4)          AS "AVG_MEDIAN_INCOME_DIFF_2015_TO_2018",
    ROUND(avg_vulnerable_employees_2017, 4)      AS "AVG_VULNERABLE_EMPLOYEES_2017"
FROM state_combined
ORDER BY avg_income_diff_2015_2018 DESC
LIMIT 5;