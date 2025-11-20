WITH
/*--------------------------------------------------------------------
1. 2015 ZIP-code–level median household income
--------------------------------------------------------------------*/
zip15 AS (
    SELECT
        LPAD(TRIM("geo_id"), 5, '0')           AS zip,
        CAST("median_income" AS FLOAT)         AS med15
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS.ZIP_CODES_2015_5YR
    WHERE "median_income" IS NOT NULL
      AND CAST("median_income" AS FLOAT) > 0     -- exclude ‑666666666 & nulls
),
/*--------------------------------------------------------------------
2. 2018 ZIP-code–level median household income
--------------------------------------------------------------------*/
zip18 AS (
    SELECT
        LPAD(TRIM("geo_id"), 5, '0')           AS zip,
        CAST("median_income" AS FLOAT)         AS med18
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS.ZIP_CODES_2018_5YR
    WHERE "median_income" IS NOT NULL
      AND CAST("median_income" AS FLOAT) > 0
),
/*--------------------------------------------------------------------
3. Income difference (2018 − 2015) for ZIPs present in both years
--------------------------------------------------------------------*/
zip_diff AS (
    SELECT
        SUBSTR(z18.zip, 1, 2)      AS state_fips,
        z18.med18 - z15.med15      AS income_diff
    FROM zip18 z18
    JOIN zip15 z15
      ON z18.zip = z15.zip
),
/*--------------------------------------------------------------------
4. Average income difference per state & pick top 5 increases
--------------------------------------------------------------------*/
top5_income_change AS (
    SELECT
        state_fips,
        AVG(income_diff) AS avg_income_diff
    FROM zip_diff
    GROUP BY state_fips
    ORDER BY avg_income_diff DESC
    LIMIT 5
),
/*--------------------------------------------------------------------
5. 2017 ZIP-code–level calculation of vulnerable employees
--------------------------------------------------------------------*/
zip17_vuln AS (
    SELECT
        SUBSTR(LPAD(TRIM("geo_id"),5,'0'),1,2)                           AS state_fips,
        COALESCE("employed_wholesale_trade",0) *
            0.38423645320197042 +
        COALESCE("employed_construction",0)   *
            0.48071410777129553 +
        COALESCE("employed_arts_entertainment_recreation_accommodation_food",0) *
            0.89455676291236841 +
        COALESCE("employed_information",0)    *
            0.31315240083507306 +
        COALESCE("employed_retail_trade",0)   *
            0.51                                              AS vuln_emp_2017
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS.ZIP_CODES_2017_5YR
),
/*--------------------------------------------------------------------
6. Average vulnerable employees per state (2017)
--------------------------------------------------------------------*/
state_vuln_2017 AS (
    SELECT
        state_fips,
        AVG(vuln_emp_2017) AS avg_vulnerable_employees_2017
    FROM zip17_vuln
    GROUP BY state_fips
)
/*--------------------------------------------------------------------
7. Final result
--------------------------------------------------------------------*/
SELECT
    t.state_fips                                   AS state_fips,
    ROUND(t.avg_income_diff, 2)                    AS avg_income_diff_2015_2018,
    ROUND(v.avg_vulnerable_employees_2017, 2)      AS avg_vulnerable_employees_2017
FROM top5_income_change  t
LEFT JOIN state_vuln_2017 v
       ON t.state_fips = v.state_fips
ORDER BY t.avg_income_diff DESC;