WITH state_fips AS (
    SELECT 
        LPAD(CAST("fips" AS VARCHAR), 2, '0')           AS "state_fips",
        "state"                                         AS "state_name",
        "postal_code"                                   AS "state_code"
    FROM CENSUS_BUREAU_ACS_2.CYCLISTIC.STATE_FIPS
),

vulnerable AS (
    SELECT
        sf."state_name",
        sf."state_code",
        /* weighted‐sum of vulnerable sectors (ACS 2017 5-Year state data) */
        (
            0.38423645320197042 * COALESCE(s17."employed_wholesale_trade",0) +
            0.48071410777129553 * COALESCE(s17."occupation_natural_resources_construction_maintenance",0) +
            0.89455676291236841 * COALESCE(s17."employed_arts_entertainment_recreation_accommodation_food",0) +
            0.31315240083507306 * COALESCE(s17."employed_information",0) +
            0.51000000000000000 * COALESCE(s17."employed_retail_trade",0) +
            0.03929929839422874 * COALESCE(s17."employed_public_administration",0) +
            0.36555534476489654 * COALESCE(s17."occupation_services",0) +
            0.20323178400562944 * COALESCE(s17."employed_education_health_social",0) +
            0.36805065936180870 * COALESCE(s17."employed_transportation_warehousing_utilities",0) +
            0.40618955512572535 * COALESCE(s17."employed_manufacturing",0)
        ) AS "vulnerable_population"
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS.STATE_2017_5YR        s17
    JOIN state_fips                                                  sf
      ON sf."state_fips" = s17."geo_id"
),

income_change AS (
    /* average ZIP-level median-income change 2015→2018 by state */
    SELECT
        zb."state_code",
        AVG(z18."median_income" - z15."median_income") AS "avg_income_change_2015_2018"
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS.ZIP_CODES_2015_5YR    z15
    JOIN CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS.ZIP_CODES_2018_5YR    z18
      ON z15."geo_id" = z18."geo_id"
    JOIN CENSUS_BUREAU_ACS_2.GEO_US_BOUNDARIES.ZIP_CODES             zb
      ON zb."zip_code" = z15."geo_id"
    WHERE z15."median_income" IS NOT NULL 
      AND z18."median_income" IS NOT NULL 
      AND z15."median_income" > 0 
      AND z18."median_income" > 0
    GROUP BY zb."state_code"
)

SELECT
    v."state_name",
    v."state_code",
    ROUND(v."vulnerable_population", 4)          AS "vulnerable_population",
    ROUND(ic."avg_income_change_2015_2018", 4)   AS "avg_median_income_change_2015_2018"
FROM vulnerable v
LEFT JOIN income_change ic
       ON v."state_code" = ic."state_code"
ORDER BY v."vulnerable_population" DESC
LIMIT 10;