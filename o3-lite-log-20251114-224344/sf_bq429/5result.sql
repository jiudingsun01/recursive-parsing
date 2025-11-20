WITH income_2015 AS (
    SELECT 
        SUBSTR("geo_id", 1, 2)                         AS state_code,
        "geo_id",
        CAST("median_income" AS FLOAT)                 AS median_income_2015
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS.ZIP_CODES_2015_5YR
    WHERE "median_income" IS NOT NULL 
          AND CAST("median_income" AS FLOAT) <> -666666666
),
income_2018 AS (
    SELECT 
        SUBSTR("geo_id", 1, 2)                         AS state_code,
        "geo_id",
        CAST("median_income" AS FLOAT)                 AS median_income_2018
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS.ZIP_CODES_2018_5YR
    WHERE "median_income" IS NOT NULL 
          AND CAST("median_income" AS FLOAT) <> -666666666
),
zip_diff AS (
    SELECT 
        i18.state_code,
        i18."geo_id",
        (i18.median_income_2018 - i15.median_income_2015) AS income_diff
    FROM income_2018 i18
    JOIN income_2015 i15
      ON i18."geo_id" = i15."geo_id"
),
state_income_diff AS (
    SELECT 
        state_code,
        AVG(income_diff) AS avg_income_diff
    FROM zip_diff
    GROUP BY state_code
),
top5_states AS (
    SELECT 
        state_code,
        avg_income_diff
    FROM state_income_diff
    ORDER BY avg_income_diff DESC
    LIMIT 5
),
vulnerable_2017 AS (
    SELECT
        SUBSTR("geo_id", 1, 2)                                             AS state_code,
        AVG(
            COALESCE("employed_wholesale_trade", 0)  * 0.38423645320197042 +
            COALESCE("employed_construction", 0)    * 0.48071410777129553 +
            COALESCE("employed_arts_entertainment_recreation_accommodation_food", 0) * 0.89455676291236841 +
            COALESCE("employed_information", 0)     * 0.31315240083507306 +
            COALESCE("employed_retail_trade", 0)    * 0.51
        ) AS avg_vulnerable_employees_2017
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS.ZIP_CODES_2017_5YR
    GROUP BY SUBSTR("geo_id", 1, 2)
)
SELECT 
    t.state_code                                         AS "state_fips_code",
    ROUND(t.avg_income_diff, 4)                          AS "avg_median_income_diff_2015_2018",
    ROUND(v.avg_vulnerable_employees_2017, 4)            AS "avg_vulnerable_employees_2017"
FROM top5_states t
LEFT JOIN vulnerable_2017 v
       ON t.state_code = v.state_code
ORDER BY t.avg_income_diff DESC;