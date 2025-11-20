WITH state_vulnerability AS (

    /* -----------------------------------------------------------
       1.  Build 2017 vulnerable–population index for each state
    ----------------------------------------------------------- */
    SELECT
        sf."postal_code"                                                   AS "state_code",
        sf."state"                                                         AS "state_name",

        /* weighted-sum of sector employment counts (2017 ACS 5-YR) */
          0.38423645320197042 * COALESCE(s17."employed_wholesale_trade",0)
        + 0.48071410777129553 * COALESCE(s17."occupation_natural_resources_construction_maintenance",0)
        + 0.89455676291236841 * COALESCE(s17."employed_arts_entertainment_recreation_accommodation_food",0)
        + 0.31315240083507306 * COALESCE(s17."employed_information",0)
        + 0.51000000000000000 * COALESCE(s17."employed_retail_trade",0)
        + 0.03929929839422874 * COALESCE(s17."employed_public_administration",0)
        + 0.36555534476489654 * COALESCE(s17."occupation_services",0)
        + 0.20323178400562944 * COALESCE(s17."employed_education_health_social",0)
        + 0.36805065936180870 * COALESCE(s17."employed_transportation_warehousing_utilities",0)
        + 0.40618955512572535 * COALESCE(s17."employed_manufacturing",0)
        AS "vulnerable_population"

    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."STATE_2017_5YR"                 s17
    JOIN CENSUS_BUREAU_ACS_2.CYCLISTIC."STATE_FIPS"                             sf
         ON LPAD(sf."fips", 2, '0') = s17."geo_id"
),

zip_income_change AS (

    /* -----------------------------------------------------------
       2.  Compute ZIP-level median-income change (2015 → 2018)
           and aggregate to state level
    ----------------------------------------------------------- */
    SELECT
        zc."state_code",
        AVG(i18."median_income" - i15."median_income")  AS "avg_median_income_change"
    FROM  CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."ZIP_CODES_2015_5YR"  i15
    JOIN  CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."ZIP_CODES_2018_5YR"  i18
          ON i15."geo_id" = i18."geo_id"                         -- ZIP code match
    JOIN  CENSUS_BUREAU_ACS_2.GEO_US_BOUNDARIES."ZIP_CODES"      zc
          ON zc."zip_code" = i15."geo_id"                        -- map ZIP → state
    WHERE i15."median_income" IS NOT NULL
      AND i18."median_income" IS NOT NULL
      AND i15."median_income"  > 0
      AND i18."median_income"  > 0
      AND i15."median_income"  <> -666666666
      AND i18."median_income"  <> -666666666
    GROUP BY
        zc."state_code"
)

 /* -----------------------------------------------------------
    3.  Combine vulnerability with income-change, pick top 10
 ----------------------------------------------------------- */
SELECT
    sv."state_name",
    sv."vulnerable_population",
    zc."avg_median_income_change"
FROM
    state_vulnerability  sv
LEFT JOIN
    zip_income_change    zc
    ON sv."state_code" = zc."state_code"
ORDER BY
    sv."vulnerable_population" DESC
LIMIT 10;