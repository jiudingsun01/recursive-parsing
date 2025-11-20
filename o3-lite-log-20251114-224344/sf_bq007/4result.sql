/* ============================================================
   1.  Vulnerable-population score by state  (ACS 2017 5-YR)
   ============================================================ */
WITH state_vulnerability AS (
    SELECT
        f."state"        AS STATE_NAME,
        f."postal_code"  AS STATE_CODE,

        /* weighted sum of sector employment counts */
        (
              st."employed_wholesale_trade"                                  * 0.38423645320197042
            + st."occupation_natural_resources_construction_maintenance"     * 0.48071410777129553
            + st."employed_arts_entertainment_recreation_accommodation_food" * 0.89455676291236841
            + st."employed_information"                                      * 0.31315240083507306
            + st."employed_retail_trade"                                     * 0.51000000000000000
            + st."employed_public_administration"                            * 0.039299298394228743
            + st."occupation_services"                                       * 0.36555534476489654
            + st."employed_education_health_social"                          * 0.20323178400562944
            + st."employed_transportation_warehousing_utilities"             * 0.36805065936180870
            + st."employed_manufacturing"                                    * 0.40618955512572535
        )                                                 AS VULNERABLE_POPULATION
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."STATE_2017_5YR"  st
    JOIN CENSUS_BUREAU_ACS_2.CYCLISTIC."STATE_FIPS"              f
          ON TO_NUMBER(st."geo_id") = f."fips"
),

/* ============================================================
   2.  Average ZIP-code median income by state for 2015
   ============================================================ */
income_2015 AS (
    SELECT
        gb."state_code"                              AS STATE_CODE,
        AVG(CAST(z15."median_income" AS FLOAT))      AS AVG_MED_2015
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."ZIP_CODES_2015_5YR"  z15
    JOIN CENSUS_BUREAU_ACS_2.GEO_US_BOUNDARIES."ZIP_CODES"           gb
          ON gb."zip_code" = z15."geo_id"
    WHERE CAST(z15."median_income" AS FLOAT) > 0
    GROUP BY gb."state_code"
),

/* ============================================================
   3.  Average ZIP-code median income by state for 2018
   ============================================================ */
income_2018 AS (
    SELECT
        gb."state_code"                              AS STATE_CODE,
        AVG(CAST(z18."median_income" AS FLOAT))      AS AVG_MED_2018
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."ZIP_CODES_2018_5YR"  z18
    JOIN CENSUS_BUREAU_ACS_2.GEO_US_BOUNDARIES."ZIP_CODES"           gb
          ON gb."zip_code" = z18."geo_id"
    WHERE CAST(z18."median_income" AS FLOAT) > 0
    GROUP BY gb."state_code"
),

/* ============================================================
   4.  Median-income change 2015 → 2018
   ============================================================ */
income_change AS (
    SELECT
        i18.STATE_CODE,
        i18.AVG_MED_2018 - i15.AVG_MED_2015 AS AVG_MEDIAN_INCOME_CHANGE
    FROM income_2018 i18
    JOIN income_2015 i15
          ON i18.STATE_CODE = i15.STATE_CODE
),

/* ============================================================
   5.  Combine vulnerability with income change
   ============================================================ */
combined AS (
    SELECT
        v.STATE_NAME,
        v.STATE_CODE,
        v.VULNERABLE_POPULATION,
        ic.AVG_MEDIAN_INCOME_CHANGE
    FROM state_vulnerability v
    LEFT JOIN income_change ic
           ON ic.STATE_CODE = v.STATE_CODE
)

/* ============================================================
   6.  Top-10 states by vulnerable population with income change
   ============================================================ */
SELECT
    STATE_NAME,
    STATE_CODE,
    ROUND(VULNERABLE_POPULATION       , 2) AS VULNERABLE_POPULATION,
    ROUND(AVG_MEDIAN_INCOME_CHANGE    , 2) AS AVG_MEDIAN_INCOME_CHANGE_2015_TO_2018
FROM combined
ORDER BY VULNERABLE_POPULATION DESC
LIMIT 10;