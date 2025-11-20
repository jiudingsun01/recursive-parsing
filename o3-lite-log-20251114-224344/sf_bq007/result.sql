/* ---------------------------------------------------------------
   1. Vulnerable-population score for every state (ACS 2017 5-YR)
   2. Average ZIP-code median-income change (2015 → 2018)
   3. Combine and list 10 most-vulnerable states
---------------------------------------------------------------- */
WITH
/* ---------- 1)  Vulnerability score (weighted employment) ------ */
state_vulnerability AS (
    SELECT
        sf."state"                                               AS state_name,
        sf."postal_code"                                         AS STATE_CODE,
            s."employed_wholesale_trade"        * 0.38423645320197042 +
            s."occupation_natural_resources_construction_maintenance" * 0.48071410777129553 +
            s."employed_arts_entertainment_recreation_accommodation_food" * 0.89455676291236841 +
            s."employed_information"            * 0.31315240083507306 +
            s."employed_retail_trade"           * 0.51 +
            s."employed_public_administration"  * 0.039299298394228743 +
            s."occupation_services"             * 0.36555534476489654 +
            s."employed_education_health_social"* 0.20323178400562944 +
            s."employed_transportation_warehousing_utilities" * 0.3680506593618087 +
            s."employed_manufacturing"          * 0.40618955512572535      AS vulnerable_population
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."STATE_2017_5YR"  s
    JOIN CENSUS_BUREAU_ACS_2.CYCLISTIC."STATE_FIPS"             sf
      ON TO_NUMBER(s."geo_id") = sf."fips"
),
/* ---------- 2)  ZIP-code median-income change 2015 → 2018 ------- */
zip_income_2015 AS (
    SELECT
        LPAD(CAST(z15."geo_id" AS TEXT), 5, '0')            AS zip_code,
        z15."median_income"                                 AS median_2015
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."ZIP_CODES_2015_5YR" z15
    WHERE z15."median_income" IS NOT NULL
      AND z15."median_income" <> -666666666
),
zip_income_2018 AS (
    SELECT
        LPAD(CAST(z18."geo_id" AS TEXT), 5, '0')            AS zip_code,
        z18."median_income"                                 AS median_2018
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."ZIP_CODES_2018_5YR" z18
    WHERE z18."median_income" IS NOT NULL
      AND z18."median_income" <> -666666666
),
zip_income_delta AS (
    SELECT
        p18.zip_code,
        p18.median_2018 - p15.median_2015                   AS income_change
    FROM zip_income_2018 p18
    JOIN zip_income_2015 p15
      ON p18.zip_code = p15.zip_code
),
state_income_change AS (
    SELECT
        zips."state_code"                                   AS STATE_CODE,
        AVG(zid.income_change)                              AS avg_median_income_change
    FROM CENSUS_BUREAU_ACS_2.GEO_US_BOUNDARIES."ZIP_CODES"  zips
    JOIN zip_income_delta zid
      ON zips."zip_code" = zid.zip_code
    GROUP BY STATE_CODE
)
/* ---------- 3)  Combine & rank ---------------------------------- */
SELECT
    sv.state_name,
    sv.STATE_CODE                         AS state_code,
    ROUND(sv.vulnerable_population, 4)    AS vulnerable_population,
    ROUND(sic.avg_median_income_change, 4)AS avg_median_income_change_2015_to_2018
FROM state_vulnerability sv
LEFT JOIN state_income_change sic
       ON sv.STATE_CODE = sic.STATE_CODE
ORDER BY sv.vulnerable_population DESC
LIMIT 10;