WITH
/* ---------- 2015 ZIP-level median income ---------- */
zip15 AS (
    SELECT
        "geo_id",
        LPAD(SUBSTR("geo_id",1,2),2,'0')                       AS state_fips,
        CAST("median_income" AS FLOAT)                          AS med_inc_2015
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."ZIP_CODES_2015_5YR"
    WHERE "median_income" IS NOT NULL
      AND CAST("median_income" AS FLOAT) <> -666666666
),

/* ---------- 2018 ZIP-level median income ---------- */
zip18 AS (
    SELECT
        "geo_id",
        LPAD(SUBSTR("geo_id",1,2),2,'0')                       AS state_fips,
        CAST("median_income" AS FLOAT)                          AS med_inc_2018
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."ZIP_CODES_2018_5YR"
    WHERE "median_income" IS NOT NULL
      AND CAST("median_income" AS FLOAT) <> -666666666
),

/* ---------- Income difference between 2015 and 2018 ---------- */
zip_change AS (
    SELECT
        z18."geo_id",
        z18.state_fips,
        z18.med_inc_2018 - z15.med_inc_2015                     AS income_diff
    FROM zip18 z18
    JOIN zip15 z15
      ON z18."geo_id" = z15."geo_id"
),

/* ---------- 2017 ZIP-level vulnerable employees (weighted) ---------- */
zip17_vuln AS (
    SELECT
        "geo_id",
        LPAD(SUBSTR("geo_id",1,2),2,'0')                       AS state_fips,
        COALESCE("employed_wholesale_trade",0) * 0.38423645320197042 +
        COALESCE("employed_construction",0)   * 0.48071410777129553 +
        COALESCE("employed_arts_entertainment_recreation_accommodation_food",0) * 0.89455676291236841 +
        COALESCE("employed_information",0)    * 0.31315240083507306 +
        COALESCE("employed_retail_trade",0)   * 0.51            AS vuln_employees_2017
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."ZIP_CODES_2017_5YR"
),

/* ---------- Combine income change with vulnerable employees ---------- */
zip_combined AS (
    SELECT
        c.state_fips,
        c.income_diff,
        v.vuln_employees_2017
    FROM zip_change c
    JOIN zip17_vuln v
      ON c."geo_id" = v."geo_id"
)

/* ---------- Aggregate by state and select top 5 ---------- */
SELECT
    state_fips                                     AS state_code,
    ROUND(AVG(income_diff),4)                      AS avg_median_income_diff_2015_2018,
    ROUND(AVG(vuln_employees_2017),4)              AS avg_vulnerable_employees_2017
FROM zip_combined
GROUP BY state_fips
ORDER BY avg_median_income_diff_2015_2018 DESC
LIMIT 5;