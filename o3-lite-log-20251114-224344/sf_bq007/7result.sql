WITH state_vulnerability AS (   /* 1. 2017 ACS 5-Year state-level vulnerable population */
    SELECT
        f."state"                        AS STATE_NAME,
        f."postal_code"                  AS STATE_CODE,
        ROUND(
              s."employed_wholesale_trade"      * 0.38423645320197042
            + s."occupation_natural_resources_construction_maintenance" * 0.48071410777129553
            + s."employed_arts_entertainment_recreation_accommodation_food" * 0.89455676291236841
            + s."employed_information"          * 0.31315240083507306
            + s."employed_retail_trade"         * 0.51
            + s."employed_public_administration"* 0.039299298394228743
            + s."occupation_services"           * 0.36555534476489654
            + s."employed_education_health_social" * 0.20323178400562944
            + s."employed_transportation_warehousing_utilities" * 0.3680506593618087
            + s."employed_manufacturing"        * 0.40618955512572535
        , 4) AS VULNERABLE_POPULATION
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."STATE_2017_5YR"  s
    JOIN CENSUS_BUREAU_ACS_2.CYCLISTIC."STATE_FIPS"              f
      ON CAST(s."geo_id" AS INTEGER) = f."fips"
),
zip_income_2015 AS (           /* 2. Average ZIP-level median income per state, 2015 */
    SELECT
        g."state_code"                            AS STATE_CODE,
        AVG(CAST(z."median_income" AS DOUBLE))    AS AVG_INCOME_2015
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."ZIP_CODES_2015_5YR" z
    JOIN CENSUS_BUREAU_ACS_2.GEO_US_BOUNDARIES."ZIP_CODES" g
      ON g."zip_code" = z."geo_id"
    WHERE z."median_income" IS NOT NULL
      AND CAST(z."median_income" AS DOUBLE) > 0          /* exclude sentinel / missing */
    GROUP BY g."state_code"
),
zip_income_2018 AS (           /* 3. Average ZIP-level median income per state, 2018 */
    SELECT
        g."state_code"         AS STATE_CODE,
        AVG(z."median_income") AS AVG_INCOME_2018
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."ZIP_CODES_2018_5YR" z
    JOIN CENSUS_BUREAU_ACS_2.GEO_US_BOUNDARIES."ZIP_CODES" g
      ON g."zip_code" = z."geo_id"
    WHERE z."median_income" IS NOT NULL
      AND z."median_income" > 0
    GROUP BY g."state_code"
),
income_change AS (             /* 4. Compute average median-income change 2015→2018 */
    SELECT
        p.STATE_CODE,
        ROUND(e.AVG_INCOME_2018 - p.AVG_INCOME_2015, 4) AS AVG_MEDIAN_INCOME_CHANGE
    FROM zip_income_2015 p
    JOIN zip_income_2018 e
      ON p.STATE_CODE = e.STATE_CODE
)
SELECT                               /* 5. Top 10 states by vulnerable population */
    v.STATE_NAME,
    v.VULNERABLE_POPULATION,
    i.AVG_MEDIAN_INCOME_CHANGE
FROM state_vulnerability v
JOIN income_change i
  ON v.STATE_CODE = i.STATE_CODE
ORDER BY v.VULNERABLE_POPULATION DESC
LIMIT 10;