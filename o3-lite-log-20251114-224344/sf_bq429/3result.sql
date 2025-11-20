WITH zcta15 AS (   -- 2015 ZIP (ZCTA5) median income
    SELECT
        SUBSTR("geo_id", 1, 2)                        AS state_fips,
        "geo_id",
        "median_income"                               AS income_2015
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."ZCTA5_2015_5YR"
    WHERE "median_income" IS NOT NULL
      AND "median_income" > 0
),
zcta18 AS (   -- 2018 ZIP (ZCTA5) median income
    SELECT
        SUBSTR("geo_id", 1, 2)                        AS state_fips,
        "geo_id",
        "median_income"                               AS income_2018
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."ZCTA5_2018_5YR"
    WHERE "median_income" IS NOT NULL
      AND "median_income" > 0
),
diff_by_zip AS (   -- income difference per ZIP
    SELECT
        z15.state_fips,
        z15."geo_id",
        z18.income_2018 - z15.income_2015             AS income_diff
    FROM zcta15 z15
    JOIN zcta18 z18
      ON z15."geo_id" = z18."geo_id"
),
avg_diff_state AS (   -- average difference per state
    SELECT
        state_fips,
        AVG(income_diff)                              AS avg_income_diff
    FROM diff_by_zip
    GROUP BY state_fips
),
vulnerable17 AS (   -- 2017 weighted vulnerable employment per ZIP
    SELECT
        SUBSTR("geo_id", 1, 2)                                   AS state_fips,
        COALESCE("employed_wholesale_trade", 0)  * 0.38423645320197042 +
        COALESCE("employed_construction", 0)     * 0.48071410777129553 +
        COALESCE("employed_arts_entertainment_recreation_accommodation_food", 0)
                                                * 0.89455676291236841 +
        COALESCE("employed_information", 0)      * 0.31315240083507306 +
        COALESCE("employed_retail_trade", 0)     * 0.51              AS vulnerable_emp
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."ZCTA5_2017_5YR"
),
avg_vulnerable_state AS (   -- average vulnerable employment per state
    SELECT
        state_fips,
        AVG(vulnerable_emp)                         AS avg_vulnerable_emp
    FROM vulnerable17
    GROUP BY state_fips
)
SELECT
    a.state_fips,
    ROUND(a.avg_income_diff, 2)        AS avg_median_income_diff_2015_2018,
    ROUND(v.avg_vulnerable_emp, 2)     AS avg_vulnerable_employees_2017
FROM avg_diff_state a
JOIN avg_vulnerable_state v
  ON a.state_fips = v.state_fips
ORDER BY a.avg_income_diff DESC
LIMIT 5;