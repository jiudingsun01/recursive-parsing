/*---------------------------------------------------------------
  Top-5 states (FIPS-code = first two digits of ZCTA GEOID) with the
  largest increase in average ZIP-code–level median household income
  from 2015 to 2018, together with their 2017 average number of
  “vulnerable” employees (weighted employment in wholesale trade,
  construction, arts/entertainment/recreation/accommodation/food,
  information, and retail trade industries).

  Data sources (ACS 5-Year, ZIP-code tabulation areas):
    • ZCTA5_2015_5YR  – median income 2015
    • ZCTA5_2018_5YR  – median income 2018
    • ZCTA5_2017_5YR  – employment counts 2017
----------------------------------------------------------------*/
WITH
/* 1. 2015 average median income by state */
avg_income_2015 AS (
    SELECT
        SUBSTR("geo_id", 1, 2)                     AS state_fips,
        AVG("median_income")                       AS avg_income_2015
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."ZCTA5_2015_5YR"
    WHERE "median_income" IS NOT NULL
      AND "median_income" > 0                     -- filter out invalid entries
    GROUP BY state_fips
),

/* 2. 2018 average median income by state */
avg_income_2018 AS (
    SELECT
        SUBSTR("geo_id", 1, 2)                     AS state_fips,
        AVG("median_income")                       AS avg_income_2018
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."ZCTA5_2018_5YR"
    WHERE "median_income" IS NOT NULL
      AND "median_income" > 0
    GROUP BY state_fips
),

/* 3. Income difference */
income_diff AS (
    SELECT
        a.state_fips,
        b.avg_income_2018 - a.avg_income_2015       AS avg_income_diff
    FROM avg_income_2015 a
    JOIN avg_income_2018 b
      ON a.state_fips = b.state_fips
),

/* 4. 2017 average vulnerable-employee index by state */
vulnerable_2017 AS (
    SELECT
        SUBSTR("geo_id", 1, 2) AS state_fips,
        AVG(
              COALESCE("employed_wholesale_trade", 0) * 0.38423645320197042 +
              COALESCE("employed_construction", 0)     * 0.48071410777129553 +
              COALESCE("employed_arts_entertainment_recreation_accommodation_food", 0)
                                                     * 0.89455676291236841 +
              COALESCE("employed_information", 0)     * 0.31315240083507306 +
              COALESCE("employed_retail_trade", 0)    * 0.51
        ) AS avg_vulnerable_employees_2017
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."ZCTA5_2017_5YR"
    GROUP BY state_fips
)

/* 5. Combine and pick top 5 states */
SELECT
    inc.state_fips                                                AS state_fips,
    ROUND(inc.avg_income_diff, 4)          AS avg_income_diff_2015_to_2018,
    ROUND(vul.avg_vulnerable_employees_2017, 4) AS avg_vulnerable_employees_2017
FROM income_diff inc
JOIN vulnerable_2017 vul
  ON inc.state_fips = vul.state_fips
ORDER BY avg_income_diff_2015_to_2018 DESC
LIMIT 5;