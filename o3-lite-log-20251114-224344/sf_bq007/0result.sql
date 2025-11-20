/* -------------------------------------------------------------
   Top 10 states by 2017 vulnerable-population score together
   with the average ZIP-code median-income change (2018 – 2015)
---------------------------------------------------------------- */
WITH
/* ---------- 1.  2017 weighted-vulnerability score ------------- */
state_vulnerability AS (
    SELECT
        sf."postal_code"                                        AS state_code,
        /* weighted sum of 2017 employment counts               */
          (s."employed_wholesale_trade"      * 0.38423645320197042)
        + (s."occupation_natural_resources_construction_maintenance"
                                              * 0.48071410777129553)
        + (s."employed_arts_entertainment_recreation_accommodation_food"
                                              * 0.89455676291236841)
        + (s."employed_information"          * 0.31315240083507306)
        + (s."employed_retail_trade"         * 0.51000000000000000)
        + (s."employed_public_administration"* 0.03929929839422874)
        + (s."occupation_services"           * 0.36555534476489654)
        + (s."employed_education_health_social"
                                              * 0.20323178400562944)
        + (s."employed_transportation_warehousing_utilities"
                                              * 0.36805065936180870)
        + (s."employed_manufacturing"        * 0.40618955512572535)
        AS vulnerability_score
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS.STATE_2017_5YR            AS s
    JOIN CENSUS_BUREAU_ACS_2.CYCLISTIC.STATE_FIPS                        AS sf
         ON sf."fips" = CAST(s."geo_id" AS INT)
),
/* ---------- 2.  ZIP-code → state look-up ---------------------- */
zip_state AS (
    SELECT
        z."zip_code"   AS zip,
        z."state_code" AS state_code
    FROM CENSUS_BUREAU_ACS_2.GEO_US_BOUNDARIES.ZIP_CODES z
),
/* ---------- 3.  Average ZIP-code median income, 2015 ---------- */
income_2015 AS (
    SELECT
        zs.state_code,
        AVG(CAST(z15."median_income" AS FLOAT)) AS avg_income_2015
    FROM zip_state zs
    JOIN CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS.ZIP_CODES_2015_5YR z15
         ON z15."geo_id" = zs.zip
    WHERE z15."median_income" IS NOT NULL
      AND CAST(z15."median_income" AS FLOAT) > 0
    GROUP BY zs.state_code
),
/* ---------- 4.  Average ZIP-code median income, 2018 ---------- */
income_2018 AS (
    SELECT
        zs.state_code,
        AVG(z18."median_income") AS avg_income_2018
    FROM zip_state zs
    JOIN CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS.ZIP_CODES_2018_5YR z18
         ON z18."geo_id" = zs.zip
    WHERE z18."median_income" IS NOT NULL
      AND z18."median_income" > 0
    GROUP BY zs.state_code
),
/* ---------- 5.  Income change between 2015 and 2018 ----------- */
income_change AS (
    SELECT
        i18.state_code,
        (i18.avg_income_2018 - i15.avg_income_2015) AS income_change
    FROM income_2018 i18
    JOIN income_2015 i15
      ON i18.state_code = i15.state_code
)
/* ---------- 6.  Final selection ------------------------------ */
SELECT
    sv.state_code,
    ROUND(sv.vulnerability_score, 4)       AS vulnerability_score,
    ROUND(ic.income_change, 4)             AS avg_median_income_change
FROM state_vulnerability sv
LEFT JOIN income_change ic
       ON sv.state_code = ic.state_code
ORDER BY sv.vulnerability_score DESC
LIMIT 10;