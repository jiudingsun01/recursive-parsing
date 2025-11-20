WITH median_2015 AS (   -- 2015 ZIP-level median income
    SELECT
        "geo_id"                               AS zip,
        CAST("median_income" AS FLOAT)         AS mi15
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS.ZIP_CODES_2015_5YR
    WHERE "median_income" IS NOT NULL
      AND "median_income" <> -666666666
),
median_2018 AS (        -- 2018 ZIP-level median income
    SELECT
        "geo_id"                               AS zip,
        CAST("median_income" AS FLOAT)         AS mi18
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS.ZIP_CODES_2018_5YR
    WHERE "median_income" IS NOT NULL
      AND "median_income" <> -666666666
),
income_diff AS (        -- change in median income (2018-2015)
    SELECT
        p.zip,
        (e.mi18 - p.mi15)  AS diff
    FROM median_2015 p
    JOIN median_2018 e
      ON p.zip = e.zip
),
vulnerable_2017 AS (    -- 2017 vulnerable-employment index
    SELECT
        "geo_id" AS zip,
        COALESCE("employed_wholesale_trade",0)  * 0.38423645320197042 +
        COALESCE("employed_construction",0)     * 0.48071410777129553 +
        COALESCE("employed_arts_entertainment_recreation_accommodation_food",0)
                                                   * 0.89455676291236841 +
        COALESCE("employed_information",0)      * 0.31315240083507306 +
        COALESCE("employed_retail_trade",0)     * 0.51             AS vulnerable_emp
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS.ZIP_CODES_2017_5YR
),
combined AS (           -- join income change with 2017 vulnerability
    SELECT
        SUBSTR(d.zip,1,2)        AS state_fips,   -- state FIPS from ZIP
        d.diff,
        v.vulnerable_emp
    FROM income_diff d
    JOIN vulnerable_2017 v
      ON d.zip = v.zip
)
SELECT
    state_fips,
    ROUND(AVG(diff), 4)          AS avg_median_income_diff_2015_2018,
    ROUND(AVG(vulnerable_emp),4) AS avg_vulnerable_employees_2017
FROM combined
GROUP BY state_fips
ORDER BY avg_median_income_diff_2015_2018 DESC
LIMIT 5;